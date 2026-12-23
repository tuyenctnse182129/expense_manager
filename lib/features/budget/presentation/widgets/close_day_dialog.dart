import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../controllers/budget_controller.dart';
import '../pages/select_days_adjustment_page.dart';

class CloseDayDialog extends ConsumerWidget {
  final DailyBudget dailyBudget;
  final int cycleId;

  const CloseDayDialog({
    super.key,
    required this.dailyBudget,
    required this.cycleId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final difference = dailyBudget.plannedBudget - dailyBudget.actualSpent;
    final isSurplus = difference > 0;
    final isPerfect = difference == 0;

    String gifPath;
    if (isPerfect) {
      gifPath = 'lib/assets/animations/day_perfect.gif';
    } else if (isSurplus) {
      gifPath = 'lib/assets/animations/day_surplus.gif';
    } else {
      gifPath = 'lib/assets/animations/day_deficit.gif';
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Chốt ngày', style: AppTextStyles.titleLarge),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ngân sách: ${currencyFormat.format(dailyBudget.plannedBudget)} đ',
            ),
            const SizedBox(height: 4),
            Text('Đã chi: ${currencyFormat.format(dailyBudget.actualSpent)} đ'),
            const Divider(height: 20),

            // Animated GIF display with safe fallback errorBuilder
            Center(
              child: Image.asset(
                gifPath,
                height: 100,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 8),

            if (isPerfect)
              const Text(
                'Bạn đã chi tiêu hoàn hảo trong ngày hôm nay!',
                style: TextStyle(
                  color: AppColors.positive,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              )
            else if (isSurplus)
              Text(
                'Bạn đã quản lý tài chính rất tốt và còn dư ${currencyFormat.format(difference)} đ ngày hôm nay!',
                style: const TextStyle(
                  color: AppColors.positive,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              )
            else
              Text(
                'Hôm nay bạn chi tiêu vượt ngân sách ${currencyFormat.format(difference.abs())} đ. Hãy cân đối cho những ngày tới nhé!',
                style: const TextStyle(
                  color: AppColors.negative,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),

            if (!isPerfect) ...[
              const SizedBox(height: 16),
              const Text(
                'Bạn muốn xử lý phần tiền này thế nào?',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 12),
              // Option 1
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final repo = ref.read(budgetRepositoryProvider);
                    await repo.closeDailyBudget(dailyBudget.id);
                    await repo.distributeAdjustmentEvenly(
                      cycleId,
                      difference,
                      dailyBudget.date,
                    );
                    ref.invalidate(dailyBudgetsProvider(cycleId));
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Đã chốt ngày và phân bổ đều cho các ngày còn lại!',
                          ),
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('1. Chia đều vào các ngày còn lại'),
                ),
              ),
              const SizedBox(height: 8),
              // Option 2
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final repo = ref.read(budgetRepositoryProvider);
                    await repo.closeDailyBudget(dailyBudget.id);
                    if (context.mounted) {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SelectDaysAdjustmentPage(
                            cycleId: cycleId,
                            difference: difference,
                            fromDate: dailyBudget.date,
                          ),
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('2. Chọn ngày để phân bổ'),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (isPerfect)
          ElevatedButton(
            onPressed: () async {
              final repo = ref.read(budgetRepositoryProvider);
              await repo.closeDailyBudget(dailyBudget.id);
              ref.invalidate(dailyBudgetsProvider(cycleId));
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã chốt ngày thành công!')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFC8F8A),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Đóng'),
          )
        else
          ElevatedButton(
            onPressed: () async {
              final repo = ref.read(budgetRepositoryProvider);
              await repo.handleDayClosureLater(
                cycleId,
                dailyBudget.id,
                difference,
              );
              ref.invalidate(dailyBudgetsProvider(cycleId));
              ref.invalidate(walletBalanceProvider(cycleId));
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã đưa tiền thừa/thiếu vào ví điều chỉnh!'),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFC8F8A),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Để xử lý sau'),
          ),
      ],
    );
  }
}
