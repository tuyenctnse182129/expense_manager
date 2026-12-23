import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/utils/event_category.dart';
import '../../controllers/event_controller.dart';
import '../../../domain/models/event.dart';
import '../../../domain/models/event_expense.dart';
import '../../../domain/models/event_expense_contribution.dart';
import '../../../domain/models/event_participant.dart';

const List<Color> _chartColors = [
  Color(0xFF8C63DA), // Momoji primary purple
  Color(0xFF42A5F5), // Blue
  Color(0xFFFF9800), // Orange
  Color(0xFF66BB6A), // Green
  Color(0xFFEC407A), // Pink
  Color(0xFF26C6DA), // Cyan
  Color(0xFFFFCA28), // Amber
  Color(0xFFAB47BC), // Deep Purple
  Color(0xFF78909C), // Blue Grey
];

int _deterministicHash(String input) {
  int hash = 0;
  for (int i = 0; i < input.length; i++) {
    hash = (31 * hash + input.codeUnitAt(i)) & 0x7FFFFFFF;
  }
  return hash;
}

class _EventCategoryItem {
  final EventCategoryDm2 category;
  final int totalAmount;
  final double percentage;
  final Color color;

  _EventCategoryItem({
    required this.category,
    required this.totalAmount,
    required this.percentage,
    required this.color,
  });
}

class EventReportsTab extends ConsumerStatefulWidget {
  final Event event;

  const EventReportsTab({super.key, required this.event});

  @override
  ConsumerState<EventReportsTab> createState() => _EventReportsTabState();
}

class _EventReportsTabState extends ConsumerState<EventReportsTab> {
  int _subTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(eventExpensesProvider(widget.event.id));
    final participantsAsync = ref.watch(
      eventParticipantsProvider(widget.event.id),
    );
    final allContribsAsync = ref.watch(
      eventAllContributionsProvider(widget.event.id),
    );

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            participantsAsync.when(
              data: (participants) {
                final isSingleMember = participants.length <= 1;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sub-tabs Switcher (Only show if multi-member event)
                    if (!isSingleMember) ...[
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(child: _buildSubTabButton('Chung', 0)),
                            Expanded(child: _buildSubTabButton('Cá nhân', 1)),
                            Expanded(
                              child: _buildSubTabButton('Nhóm riêng', 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    expensesAsync.when(
                      data: (expenses) {
                        return allContribsAsync.when(
                          data: (allContribs) {
                            if (isSingleMember) {
                              return _EventDonutChart(
                                event: widget.event,
                                expenses: expenses,
                              );
                            } else {
                              if (_subTabIndex == 0) {
                                return _buildGeneralDashboard(
                                  expenses,
                                  participants,
                                  allContribs,
                                );
                              } else if (_subTabIndex == 1) {
                                return _buildPersonalDashboard(
                                  expenses,
                                  participants,
                                  allContribs,
                                );
                              } else {
                                return _buildGroupDashboard(
                                  expenses,
                                  participants,
                                  allContribs,
                                );
                              }
                            }
                          },
                          loading: () => const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                          error: (err, _) => Center(child: Text('Lỗi: $err')),
                        );
                      },
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                      error: (err, _) => Center(child: Text('Lỗi: $err')),
                    ),
                  ],
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (err, _) => Center(child: Text('Lỗi: $err')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubTabButton(String label, int index) {
    final isSelected = _subTabIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _subTabIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : AppColors.textSecondary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  // --- TAB CHUNG (MULTI MEMBER) ---
  Widget _buildGeneralDashboard(
    List<EventExpense> expenses,
    List<EventParticipant> participants,
    List<EventExpenseContribution> allContribs,
  ) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');

    final generalExpenses = expenses.where((e) => e.isGeneral).toList();
    final generalExpIds = generalExpenses.map((e) => e.id).toSet();
    final generalContribs = allContribs
        .where((c) => generalExpIds.contains(c.expenseId))
        .toList();

    final totalGeneralPaid = generalContribs.fold<int>(
      0,
      (int sum, c) => sum + c.paidAmount,
    );

    final Map<int, int> memberPaid = {};
    final Map<int, int> memberCostShare = {};

    for (var c in generalContribs) {
      memberPaid[c.participantId] =
          (memberPaid[c.participantId] ?? 0) + c.paidAmount;
      memberCostShare[c.participantId] =
          (memberCostShare[c.participantId] ?? 0) + c.costShare;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // QUYẾT TOÁN THÀNH VIÊN (CHUNG) at top
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'QUYẾT TOÁN THÀNH VIÊN (CHUNG)',
                style: AppTextStyles.titleMedium,
              ),
              const SizedBox(height: 4),
              const Text(
                'Số dư quyết toán = Tổng tiền đã góp - Tổng chi phí phải chịu',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const Divider(height: 20, color: AppColors.divider),
              if (participants.isEmpty)
                const Text('Chưa có thành viên.')
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: participants.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 16, color: AppColors.divider),
                  itemBuilder: (context, index) {
                    final p = participants[index];
                    final paid = memberPaid[p.id] ?? 0;
                    final costShare = memberCostShare[p.id] ?? 0;
                    final balance = paid - costShare;

                    Color balanceColor = AppColors.positive;
                    String balanceText = 'Vừa đủ';

                    if (balance > 0) {
                      balanceColor = AppColors.primary;
                      balanceText =
                          'Góp dư +${currencyFormat.format(balance)} đ';
                    } else if (balance < 0) {
                      balanceColor = AppColors.negative;
                      balanceText =
                          'Góp thiếu ${currencyFormat.format(balance)} đ';
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  p.emojiAvatar,
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  p.name,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: balanceColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                balanceText,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: balanceColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Đã góp: ${currencyFormat.format(paid)} đ',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              'Nghĩa vụ chi phí: ${currencyFormat.format(costShare)} đ',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Donut Chart + 2 Summary Cards (Chi tiêu & Thành viên góp) + Category List
        _EventDonutChart(
          event: widget.event,
          expenses: generalExpenses,
          totalPaid: totalGeneralPaid,
        ),
      ],
    );
  }

  // --- TAB CÁ NHÂN (MULTI MEMBER) ---
  Widget _buildPersonalDashboard(
    List<EventExpense> expenses,
    List<EventParticipant> participants,
    List<EventExpenseContribution> allContribs,
  ) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    final personalExpenses = expenses.where((e) => e.isPersonal).toList();

    final Map<int, List<EventExpense>> memberPersonalExps = {};
    for (var e in personalExpenses) {
      if (e.ownerParticipantId != null) {
        memberPersonalExps.putIfAbsent(e.ownerParticipantId!, () => []).add(e);
      }
    }

    final pMap = {for (var p in participants) p.id: p};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (memberPersonalExps.isEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('Chưa có khoản chi cá nhân nào.'),
          ),
          const SizedBox(height: 16),
        ] else ...[
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: memberPersonalExps.entries.length,
            itemBuilder: (context, index) {
              final entry = memberPersonalExps.entries.elementAt(index);
              final p = pMap[entry.key];
              final name = p?.name ?? 'Thành viên';
              final emoji = p?.emojiAvatar ?? '🐱';
              final exps = entry.value;
              final memberTotal = exps.fold<int>(0, (sum, e) => sum + e.amount);

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(emoji, style: const TextStyle(fontSize: 18)),
                            const SizedBox(width: 8),
                            Text(
                              name,
                              style: AppTextStyles.titleMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${currencyFormat.format(memberTotal)} đ',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppColors.divider),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: exps.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 8, color: AppColors.divider),
                      itemBuilder: (context, expIndex) {
                        final exp = exps[expIndex];
                        final customCats =
                            ref
                                .watch(
                                  customCategoriesProvider(
                                    EventCategoryFamilyKey(
                                      eventId: widget.event.id,
                                      dm1Key: widget.event.categoryKey,
                                    ),
                                  ),
                                )
                                .valueOrNull ??
                            [];
                        final dm2Cat = EventCategory.getDm2Category(
                          widget.event.categoryKey,
                          exp.categoryKey,
                          customCategories: customCats,
                        );

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  dm2Cat.emoji,
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const SizedBox(width: 6),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      exp.title,
                                      style: AppTextStyles.bodyLarge.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      dateFormat.format(exp.date),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              '${currencyFormat.format(exp.amount)} đ',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ],

        // Donut Chart + Summary Card (No totalPaid)
        _EventDonutChart(event: widget.event, expenses: personalExpenses),
      ],
    );
  }

  // --- TAB NHÓM RIÊNG (MULTI MEMBER) ---
  Widget _buildGroupDashboard(
    List<EventExpense> expenses,
    List<EventParticipant> participants,
    List<EventExpenseContribution> allContribs,
  ) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    final groupExpenses = expenses.where((e) => e.isGroup).toList();

    final pMap = {for (var p in participants) p.id: p};

    final Map<String, List<EventExpense>> normalizedGroupMap = {};
    for (var exp in groupExpenses) {
      final expContribs = allContribs
          .where((c) => c.expenseId == exp.id)
          .toList();
      final memberIds = expContribs.map((c) => c.participantId).toList()
        ..sort();
      final key = memberIds.join(',');
      normalizedGroupMap.putIfAbsent(key, () => []).add(exp);
    }

    const groupNames = [
      'こもれび',
      'ひなた',
      'しずく',
      'そよかぜ',
      'わかば',
      'こだま',
      'ふたば',
      'みどり',
      'のはら',
      'あおば',
    ];

    const groupIcons = [
      '🍄',
      '💐',
      '🌸',
      '🌼',
      '🌷',
      '🌹',
      '🌻',
      '🌺',
      '🌾',
      '🍁',
      '🎋',
      '🍀',
      '🌵',
      '🎄',
      '🌱',
      '🌿',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (normalizedGroupMap.isNotEmpty) ...[
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: normalizedGroupMap.entries.length,
            itemBuilder: (context, index) {
              final entry = normalizedGroupMap.entries.elementAt(index);
              final memberIdsStr = entry.key;
              final groupExps = entry.value;

              final memberIds = memberIdsStr.isEmpty
                  ? <int>[]
                  : memberIdsStr.split(',').map(int.parse).toList();
              final groupTotal = groupExps.fold<int>(
                0,
                (int sum, e) => sum + e.amount,
              );

              final groupKey = '${widget.event.id}_$memberIdsStr';
              final hash = _deterministicHash(groupKey);
              final nameIndex = hash % groupNames.length;
              final iconIndex = (hash ~/ groupNames.length) % groupIcons.length;
              final groupName = groupNames[nameIndex];
              final icon = groupIcons[iconIndex];

              // Settlement calculation for this group
              final groupExpIds = groupExps.map((e) => e.id).toSet();
              final groupContribs = allContribs
                  .where((c) => groupExpIds.contains(c.expenseId))
                  .toList();
              final groupPaid = groupContribs.fold<int>(
                0,
                (sum, c) => sum + c.paidAmount,
              );

              final Map<int, int> memberPaid = {};
              final Map<int, int> memberCostShare = {};

              for (var c in groupContribs) {
                memberPaid[c.participantId] =
                    (memberPaid[c.participantId] ?? 0) + c.paidAmount;
                memberCostShare[c.participantId] =
                    (memberCostShare[c.participantId] ?? 0) + c.costShare;
              }

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Group Header Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '$icon $groupName',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: AppColors.primary,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Text(
                          '${currencyFormat.format(groupTotal)} đ',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppColors.divider),

                    // Group Member Settlement Section
                    const Text(
                      'QUYẾT TOÁN THÀNH VIÊN',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (memberIds.isEmpty)
                      const Text('Chưa có thành viên.')
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: memberIds.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 12, color: AppColors.divider),
                        itemBuilder: (context, mIndex) {
                          final mId = memberIds[mIndex];
                          final p = pMap[mId];
                          final pName = p?.name ?? 'Thành viên';
                          final emoji = p?.emojiAvatar ?? '🐱';
                          final paid = memberPaid[mId] ?? 0;
                          final costShare = memberCostShare[mId] ?? 0;
                          final balance = paid - costShare;

                          Color balanceColor = AppColors.positive;
                          String balanceText = 'Vừa đủ';

                          if (balance > 0) {
                            balanceColor = AppColors.primary;
                            balanceText =
                                'Góp dư +${currencyFormat.format(balance)} đ';
                          } else if (balance < 0) {
                            balanceColor = AppColors.negative;
                            balanceText =
                                'Góp thiếu ${currencyFormat.format(balance)} đ';
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        emoji,
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        pName,
                                        style: AppTextStyles.titleMedium
                                            .copyWith(fontSize: 14),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: balanceColor.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      balanceText,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                        color: balanceColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Đã góp: ${currencyFormat.format(paid)} đ',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    'Nghĩa vụ chi phí: ${currencyFormat.format(costShare)} đ',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),

                    const Divider(height: 20, color: AppColors.divider),

                    // Group Expense List
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'DANH SÁCH CHI TIÊU',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Đã góp: ${currencyFormat.format(groupPaid)} đ',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: groupExps.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 8, color: AppColors.divider),
                      itemBuilder: (context, expIndex) {
                        final exp = groupExps[expIndex];
                        final customCats =
                            ref
                                .watch(
                                  customCategoriesProvider(
                                    EventCategoryFamilyKey(
                                      eventId: widget.event.id,
                                      dm1Key: widget.event.categoryKey,
                                    ),
                                  ),
                                )
                                .valueOrNull ??
                            [];
                        final dm2Cat = EventCategory.getDm2Category(
                          widget.event.categoryKey,
                          exp.categoryKey,
                          customCategories: customCats,
                        );

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  dm2Cat.emoji,
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const SizedBox(width: 6),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      exp.title,
                                      style: AppTextStyles.bodyLarge.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      dateFormat.format(exp.date),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              '${currencyFormat.format(exp.amount)} đ',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],

        // Donut Chart + Summary Card (No totalPaid)
        _EventDonutChart(event: widget.event, expenses: groupExpenses),
      ],
    );
  }
}

// --- EVENT DONUT CHART WIDGET ---
class _EventDonutChart extends ConsumerStatefulWidget {
  final Event event;
  final List<EventExpense> expenses;
  final int? totalPaid;

  const _EventDonutChart({
    required this.event,
    required this.expenses,
    this.totalPaid,
  });

  @override
  ConsumerState<_EventDonutChart> createState() => _EventDonutChartState();
}

class _EventDonutChartState extends ConsumerState<_EventDonutChart>
    with TickerProviderStateMixin {
  int? _selectedIndex;

  late AnimationController _revealController;
  late Animation<double> _revealAnim;

  late AnimationController _selectController;
  late Animation<double> _selectAnim;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _revealAnim = CurvedAnimation(
      parent: _revealController,
      curve: Curves.easeOutCubic,
    );
    _revealController.forward();

    _selectController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _selectAnim = CurvedAnimation(
      parent: _selectController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _revealController.dispose();
    _selectController.dispose();
    super.dispose();
  }

  void _showCategoryDetailSheet(
    BuildContext context,
    EventCategoryDm2 dm2Cat,
    List<EventExpense> categoryExpenses,
    NumberFormat currencyFormat,
    DateFormat dateFormat,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          dm2Cat.emoji,
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Chi tiết: ${dm2Cat.label}',
                        style: AppTextStyles.titleLarge,
                      ),
                    ],
                  ),
                  const Divider(height: 24, color: AppColors.divider),
                  Expanded(
                    child: categoryExpenses.isEmpty
                        ? const Center(
                            child: Text(
                              'Không có khoản chi nào trong danh mục này.',
                              style: AppTextStyles.bodyMedium,
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: categoryExpenses.length,
                            itemBuilder: (context, index) {
                              final expense = categoryExpenses[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          expense.title,
                                          style: AppTextStyles.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          dateFormat.format(expense.date),
                                          style: AppTextStyles.bodyMedium
                                              .copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '- ${currencyFormat.format(expense.amount)} đ',
                                      style: const TextStyle(
                                        color: AppColors.negative,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    final grandTotal = widget.expenses.fold<int>(0, (sum, e) => sum + e.amount);

    if (widget.expenses.isEmpty || grandTotal <= 0) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pie_chart_outline, size: 64, color: AppColors.textHint),
            SizedBox(height: 16),
            Text('Chưa có chi tiêu', style: AppTextStyles.titleLarge),
            SizedBox(height: 8),
            Text(
              'Chưa có dữ liệu chi tiêu nào trong sự kiện này.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Group expenses by DM2 category
    final Map<String, int> dm2Totals = {};
    for (var e in widget.expenses) {
      dm2Totals[e.categoryKey] = (dm2Totals[e.categoryKey] ?? 0) + e.amount;
    }

    final customCats =
        ref
            .watch(
              customCategoriesProvider(
                EventCategoryFamilyKey(
                  eventId: widget.event.id,
                  dm1Key: widget.event.categoryKey,
                ),
              ),
            )
            .valueOrNull ??
        [];
    final List<_EventCategoryItem> categoryItems = [];
    int colorIdx = 0;
    for (var entry in dm2Totals.entries) {
      if (entry.value > 0) {
        final dm2Cat = EventCategory.getDm2Category(
          widget.event.categoryKey,
          entry.key,
          customCategories: customCats,
        );
        final percentage = (entry.value / grandTotal) * 100;
        final color = _chartColors[colorIdx % _chartColors.length];
        colorIdx++;

        categoryItems.add(
          _EventCategoryItem(
            category: dm2Cat,
            totalAmount: entry.value,
            percentage: percentage,
            color: color,
          ),
        );
      }
    }

    categoryItems.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Donut Pie Chart Canvas Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final canvasWidth = constraints.maxWidth;
                  const canvasHeight = 265.0;
                  final center = Offset(canvasWidth / 2, canvasHeight / 2);

                  return GestureDetector(
                    onTapUp: (details) {
                      final localPos = details.localPosition;
                      final dx = localPos.dx - center.dx;
                      final dy = localPos.dy - center.dy;
                      final dist = sqrt(dx * dx + dy * dy);

                      if (dist >= 15 && dist <= 135) {
                        double angle = atan2(dy, dx);
                        if (angle < -pi / 2) {
                          angle += 2 * pi;
                        }

                        double currentStart = -pi / 2;
                        int? tappedIndex;

                        for (int i = 0; i < categoryItems.length; i++) {
                          final sweep =
                              (categoryItems[i].percentage / 100) * 2 * pi;
                          final currentEnd = currentStart + sweep;

                          if (angle >= currentStart && angle < currentEnd) {
                            tappedIndex = i;
                            break;
                          }
                          currentStart = currentEnd;
                        }

                        setState(() {
                          if (_selectedIndex == tappedIndex) {
                            _selectedIndex = null;
                          } else {
                            _selectedIndex = tappedIndex;
                            _selectController.forward(from: 0.0);
                          }
                        });
                      } else {
                        if (_selectedIndex != null) {
                          setState(() {
                            _selectedIndex = null;
                          });
                        }
                      }
                    },
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_revealAnim, _selectAnim]),
                      builder: (context, child) {
                        return SizedBox(
                          height: canvasHeight,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _EventPieChartPainter(
                              items: categoryItems,
                              selectedIndex: _selectedIndex,
                              revealValue: _revealAnim.value,
                              selectAnimValue: _selectAnim.value,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Tổng chi tiêu',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${currencyFormat.format(grandTotal)} đ',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Total Summary Banner Card 1: Tổng số tiền chi tiêu
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tổng số tiền chi tiêu',
                style: AppTextStyles.titleMedium,
              ),
              Text(
                '${currencyFormat.format(grandTotal)} đ',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Total Summary Banner Card 2: Tổng tiền thành viên góp
        if (widget.totalPaid != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tổng tiền thành viên góp',
                  style: AppTextStyles.titleMedium,
                ),
                Text(
                  '${currencyFormat.format(widget.totalPaid)} đ',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ] else ...[
          const SizedBox(height: 6),
        ],

        // Category Breakdown List
        const Text('Danh mục chi tiêu', style: AppTextStyles.titleMedium),
        const SizedBox(height: 8),

        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categoryItems.length,
          itemBuilder: (context, index) {
            final item = categoryItems[index];
            final pctStr = '${item.percentage.toStringAsFixed(1)}%';
            final isItemSelected = _selectedIndex == index;

            final categoryExpenses = widget.expenses
                .where((e) => e.categoryKey == item.category.key)
                .toList();

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: isItemSelected
                    ? item.color.withValues(alpha: 0.15)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: isItemSelected
                    ? Border.all(color: item.color, width: 1.5)
                    : null,
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    item.category.emoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.category.label,
                        style: AppTextStyles.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${currencyFormat.format(item.totalAmount)} đ',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: item.color.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          pctStr,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textHint,
                  ),
                  onPressed: () {
                    _showCategoryDetailSheet(
                      context,
                      item.category,
                      categoryExpenses,
                      currencyFormat,
                      dateFormat,
                    );
                  },
                ),
                onTap: () {
                  setState(() {
                    if (_selectedIndex == index) {
                      _selectedIndex = null;
                    } else {
                      _selectedIndex = index;
                      _selectController.forward(from: 0.0);
                    }
                  });
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

// --- PAINTER FOR EVENT DONUT CHART ---
class _EventPieChartPainter extends CustomPainter {
  final List<_EventCategoryItem> items;
  final int? selectedIndex;
  final double revealValue;
  final double selectAnimValue;

  _EventPieChartPainter({
    required this.items,
    this.selectedIndex,
    this.revealValue = 1.0,
    this.selectAnimValue = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = min(size.width, size.height) / 2;
    final pieRadius = baseRadius * 0.78;
    final strokeWidth = pieRadius * 0.42;
    final outerRadius = pieRadius - strokeWidth / 2;

    double startAngle = -pi / 2;
    final totalSweepLimit = 2 * pi * revealValue;

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    double currentAccumulated = 0.0;

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final fullSweep = (item.percentage / 100) * 2 * pi;

      if (currentAccumulated >= totalSweepLimit) {
        break;
      }

      double actualSweep = fullSweep;
      if (currentAccumulated + fullSweep > totalSweepLimit) {
        actualSweep = totalSweepLimit - currentAccumulated;
      }

      final midAngle = startAngle + actualSweep / 2;
      final isSelected = selectedIndex == i;

      arcPaint.color = item.color;

      Offset sliceCenter = center;
      if (isSelected) {
        final offsetDist = 8.0 * selectAnimValue;
        sliceCenter =
            center + Offset(cos(midAngle), sin(midAngle)) * offsetDist;
        arcPaint.strokeWidth = strokeWidth + 4.0 * selectAnimValue;
      } else {
        arcPaint.strokeWidth = strokeWidth;
      }

      canvas.drawArc(
        Rect.fromCircle(center: sliceCenter, radius: outerRadius),
        startAngle,
        max(0.0, actualSweep - 0.03),
        false,
        arcPaint,
      );

      // Draw Leader Line & Badge for selected item
      if (isSelected && revealValue >= 0.9) {
        final isRight = cos(midAngle) >= 0;

        final lineStart =
            sliceCenter + Offset(cos(midAngle), sin(midAngle)) * pieRadius;

        final isTop = sin(midAngle) < 0;
        final double dyElbow = (isTop ? -10.0 : 10.0) * selectAnimValue;

        final lineElbow =
            sliceCenter +
            Offset(
              cos(midAngle) * (pieRadius + 18 * selectAnimValue),
              sin(midAngle) * (pieRadius + 18 * selectAnimValue) + dyElbow,
            );

        final labelText =
            '${item.category.label} ${item.percentage.toStringAsFixed(1)}%';
        final textSpan = TextSpan(
          text: labelText,
          style: TextStyle(
            color: AppColors.textPrimary.withValues(alpha: selectAnimValue),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        );

        final textPainter = TextPainter(
          text: textSpan,
          textDirection: ui.TextDirection.ltr,
        );
        textPainter.layout();

        const badgePaddingH = 8.0;
        const badgePaddingV = 4.0;
        final badgeWidth = textPainter.width + badgePaddingH * 2;
        final badgeHeight = textPainter.height + badgePaddingV * 2;

        const gap = 12.0;

        final double candidateX = isRight
            ? lineElbow.dx + gap
            : lineElbow.dx - gap - badgeWidth;

        final double maxAllowedX = max(10.0, size.width - badgeWidth - 10.0);
        final double badgeX = candidateX.clamp(10.0, maxAllowedX);
        final double badgeY = (lineElbow.dy - badgeHeight / 2).clamp(
          4.0,
          size.height - badgeHeight - 4.0,
        );

        final double adjustedEndX = isRight
            ? badgeX - 4.0
            : badgeX + badgeWidth + 4.0;
        final double adjustedEndY = badgeY + badgeHeight / 2;
        final adjustedLineEnd = Offset(adjustedEndX, adjustedEndY);

        final linePaint = Paint()
          ..color = item.color.withValues(alpha: selectAnimValue)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke;

        final path = Path()
          ..moveTo(lineStart.dx, lineStart.dy)
          ..lineTo(lineElbow.dx, lineElbow.dy)
          ..lineTo(adjustedLineEnd.dx, adjustedLineEnd.dy);

        canvas.drawPath(path, linePaint);

        final badgeRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(badgeX, badgeY, badgeWidth, badgeHeight),
          const Radius.circular(8),
        );
        final badgeBgPaint = Paint()
          ..color = AppColors.surface.withValues(alpha: 0.95 * selectAnimValue)
          ..style = PaintingStyle.fill;
        final badgeBorderPaint = Paint()
          ..color = item.color.withValues(alpha: 0.6 * selectAnimValue)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;

        canvas.drawRRect(badgeRect, badgeBgPaint);
        canvas.drawRRect(badgeRect, badgeBorderPaint);

        textPainter.paint(
          canvas,
          Offset(badgeX + badgePaddingH, badgeY + badgePaddingV),
        );
      }

      startAngle += actualSweep;
      currentAccumulated += actualSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _EventPieChartPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.revealValue != revealValue ||
        oldDelegate.selectAnimValue != selectAnimValue;
  }
}
