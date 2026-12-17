import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../core/theme_engine.dart';
import '../models/app_models.dart';
import '../state/miss_you_controller.dart';
import '../widgets/shared_widgets.dart';

class HistoryTab extends StatefulWidget {
  final MissYouController controller;
  const HistoryTab({super.key, required this.controller});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  late int _year;
  late int _month;
  late String _selectedDateKey;

  static const _weekDays = ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি'];

  @override
  void initState() {
    super.initState();
    final now = BanglaUtils.nowServerDate();
    _year = now.year;
    _month = now.month;
    _selectedDateKey = BanglaUtils.dateKeyFromDate(now);
  }

  void _shiftMonth(int delta) {
    final dt = DateTime(_year, _month + delta, 1);
    setState(() {
      _year = dt.year;
      _month = dt.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    final metrics = ctrl.computeAllTimeMetrics();
    final badges = ctrl.computeBadges();
    final unlockedCount = badges.where((b) => b.unlocked).length;
    final anniv = ctrl.anniversaryDateKey.isNotEmpty ? BanglaUtils.computeAnniversaryInfo(ctrl.anniversaryDateKey) : null;

    final prefix = '${_year.toString().padLeft(4, '0')}-${_month.toString().padLeft(2, '0')}-';
    int myWins = 0;
    int partnerWins = 0;
    int ties = 0;
    int monthMyTotal = 0;
    int monthPartnerTotal = 0;
    final monthDaysList = <DailyStat>[];

    ctrl.dailyStatsMap.forEach((k, st) {
      if (k.startsWith(prefix)) {
        monthMyTotal += st.myCount;
        monthPartnerTotal += st.partnerCount;
        if (st.total > 0) {
          monthDaysList.add(st);
          if (BanglaUtils.isCompleted24hDay(k)) {
            if (st.winner == DayWinner.me) myWins++;
            if (st.winner == DayWinner.partner) partnerWins++;
            if (st.winner == DayWinner.tie) ties++;
          }
        }
      }
    });
    monthDaysList.sort((a, b) => b.dateKey.compareTo(a.dateKey));

    final monthTotal = monthMyTotal + monthPartnerTotal;
    final myRatio = monthTotal > 0 ? (monthMyTotal / monthTotal).clamp(0.0, 1.0) : 0.5;
    final monthTitle = BanglaUtils.formatMonthYearBangla(_year, _month);

    final leaderText = myWins > partnerWins
        ? '$monthTitle-এ আপনি এগিয়ে (${BanglaUtils.toBangla(myWins)}–${BanglaUtils.toBangla(partnerWins)})'
        : (partnerWins > myWins
            ? '$monthTitle-এ ${ctrl.partnerName} এগিয়ে (${BanglaUtils.toBangla(partnerWins)}–${BanglaUtils.toBangla(myWins)})'
            : '$monthTitle-এ সমানে সমান (${BanglaUtils.toBangla(myWins)}–${BanglaUtils.toBangla(partnerWins)})');

    final selectedStat = ctrl.dailyStatsMap[_selectedDateKey];
    final firstDay = DateTime(_year, _month, 1);
    final startOffset = firstDay.weekday % 7;
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final totalCells = ((startOffset + daysInMonth + 6) ~/ 7) * 7;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 114),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Editorial Page Header
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [p.primary.withOpacity(0.24), p.secondary.withOpacity(0.18)]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.primary.withOpacity(0.35)),
                ),
                child: Icon(Icons.auto_graph_rounded, color: p.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('হিস্টোরি ও পরিসংখ্যান', style: TextStyle(color: p.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
                    Text('প্রতিদিনের স্কোর, ক্যালেন্ডার ও অর্জন', style: TextStyle(color: p.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),

          if (anniv != null) ...[
            const SizedBox(height: 14),
            ProCard(
              palette: p,
              tint: p.primary,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [p.primary.withOpacity(0.24), p.secondary.withOpacity(0.18)]),
                      shape: BoxShape.circle,
                      border: Border.all(color: p.primary.withOpacity(0.35)),
                    ),
                    alignment: Alignment.center,
                    child: const Text('💍', style: TextStyle(fontSize: 22)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('আমাদের বিশেষ দিন', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14.5)),
                        Text(anniv.durationLine, style: TextStyle(color: p.primary, fontWeight: FontWeight.w700, fontSize: 12.5)),
                        Text(anniv.nextMilestone, style: TextStyle(color: p.textSecondary, fontSize: 11.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // 2. Monthly Championship Hero Card
          ProCard(
            palette: p,
            tint: p.secondary,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [p.primary.withOpacity(0.18), p.secondary.withOpacity(0.14)]),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.primary.withOpacity(0.32)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🏆', style: TextStyle(fontSize: 15)),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          leaderText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _miniScoreBox('${BanglaUtils.toBangla(myWins)} দিন', 'আপনার জয়', p.winMe, p),
                    const SizedBox(width: 8),
                    _miniScoreBox('${BanglaUtils.toBangla(partnerWins)} দিন', ctrl.partnerName, p.winPartner, p),
                    const SizedBox(width: 8),
                    _miniScoreBox('${BanglaUtils.toBangla(ties)} দিন', 'ড্র', p.winTie, p),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('আপনি: ${BanglaUtils.toBangla(monthMyTotal)}', style: TextStyle(color: p.winMe, fontSize: 12, fontWeight: FontWeight.w700)),
                    Text('মোট ${BanglaUtils.toBangla(monthTotal)} বার', style: TextStyle(color: p.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
                    Text('${ctrl.partnerName}: ${BanglaUtils.toBangla(monthPartnerTotal)}', style: TextStyle(color: p.winPartner, fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    height: 8,
                    color: p.winPartner.withOpacity(0.35),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: myRatio,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [p.winMe, Color.lerp(p.winMe, p.secondary, 0.25)!]),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 3. Modern Interactive Monthly Calendar Card
          ProCard(
            palette: p,
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _roundNavArrow(Icons.chevron_left_rounded, p, () => _shiftMonth(-1)),
                    Column(
                      children: [
                        Text(monthTitle, style: TextStyle(color: p.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                        Text('তারিখে ট্যাপ করে বিস্তারিত দেখুন', style: TextStyle(color: p.textMuted, fontSize: 10.5)),
                      ],
                    ),
                    _roundNavArrow(Icons.chevron_right_rounded, p, () => _shiftMonth(1)),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: _weekDays
                      .map((w) => Expanded(
                            child: Text(w, textAlign: TextAlign.center, style: TextStyle(color: p.textMuted, fontSize: 11, fontWeight: FontWeight.w700)),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: totalCells,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 6, crossAxisSpacing: 5, childAspectRatio: 0.90),
                  itemBuilder: (_, idx) {
                    final dayNum = idx - startOffset + 1;
                    if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox.shrink();
                    final dKey = '${_year.toString().padLeft(4, '0')}-${_month.toString().padLeft(2, '0')}-${dayNum.toString().padLeft(2, '0')}';
                    final st = ctrl.dailyStatsMap[dKey];
                    final isToday = dKey == ctrl.clock.todayKey;
                    final isSelected = dKey == _selectedDateKey;

                    Color fill = p.pillBg;
                    Color stroke = p.border.withOpacity(0.75);
                    Color subColor = p.textMuted;
                    String badge = '';

                    if (isToday) {
                      fill = p.primary.withOpacity(0.22);
                      stroke = p.primary;
                      subColor = p.primary;
                      badge = (st != null && st.total > 0) ? '${BanglaUtils.toBangla(st.myCount)}-${BanglaUtils.toBangla(st.partnerCount)}' : 'আজ';
                    } else if (st != null && st.total > 0) {
                      badge = '${BanglaUtils.toBangla(st.myCount)}-${BanglaUtils.toBangla(st.partnerCount)}';
                      if (st.winner == DayWinner.me) {
                        fill = p.winMe.withOpacity(0.20);
                        stroke = p.winMe.withOpacity(0.55);
                        subColor = p.winMe;
                      } else if (st.winner == DayWinner.partner) {
                        fill = p.winPartner.withOpacity(0.20);
                        stroke = p.winPartner.withOpacity(0.55);
                        subColor = p.winPartner;
                      } else {
                        fill = p.winTie.withOpacity(0.20);
                        stroke = p.winTie.withOpacity(0.55);
                        subColor = p.winTie;
                      }
                    }

                    return GestureDetector(
                      onTap: () => setState(() => _selectedDateKey = dKey),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? p.textPrimary : stroke,
                            width: isSelected ? 1.8 : 1,
                          ),
                          boxShadow: isSelected
                              ? [BoxShadow(color: p.primary.withOpacity(0.28), blurRadius: 8)]
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              BanglaUtils.toBangla(dayNum),
                              style: TextStyle(
                                color: (isToday || (st != null && st.total > 0) || isSelected) ? p.textPrimary : p.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (badge.isNotEmpty)
                              Text(badge, maxLines: 1, style: TextStyle(color: subColor, fontSize: 8.5, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _legendDot('আপনি জয়ী', p.winMe, p),
                    _legendDot('পার্টনার জয়ী', p.winPartner, p),
                    _legendDot('ড্র', p.winTie, p),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 4. Sculpted Selected-Day Insight Card
          ProCard(
            palette: p,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.primary.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.primary.withOpacity(0.30)),
                  ),
                  child: Icon(Icons.event_note_rounded, color: p.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(BanglaUtils.formatDateKeyBangla(_selectedDateKey), style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        selectedStat == null || selectedStat.total == 0
                            ? 'এই তারিখে কোনো মিস ইউ রেকর্ড নেই'
                            : 'আপনি ${BanglaUtils.toBangla(selectedStat.myCount)}  •  ${ctrl.partnerName} ${BanglaUtils.toBangla(selectedStat.partnerCount)}  (মোট ${BanglaUtils.toBangla(selectedStat.total)})',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 5. 2x2 Bento KPI Grid with Tinted Icon Halos
          Row(
            children: [
              Expanded(child: _kpiCard(Icons.local_fire_department_rounded, 'ভালোবাসার স্ট্রিক', '${BanglaUtils.toBangla(metrics.currentStreak)} দিন', 'সর্বোচ্চ: ${BanglaUtils.toBangla(metrics.bestStreak)} দিন', p.primary, p)),
              const SizedBox(width: 10),
              Expanded(child: _kpiCard(Icons.emoji_events_rounded, 'সেরা রেকর্ড দিন', '${BanglaUtils.toBangla(metrics.bestDay?.total ?? 0)} বার', metrics.bestDay != null ? BanglaUtils.formatDateKeyBangla(metrics.bestDay!.dateKey) : 'রেকর্ড নেই', p.winMe, p)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _kpiCard(Icons.insights_rounded, 'দৈনিক গড়', '${BanglaUtils.toBangla(metrics.dailyAvg.toStringAsFixed(1))} বার', 'সক্রিয়: ${BanglaUtils.toBangla(metrics.activeDays)} দিন', p.secondary, p)),
              const SizedBox(width: 10),
              Expanded(child: _kpiCard(Icons.favorite_rounded, 'সর্বমোট স্কোর', '${BanglaUtils.toBangla(metrics.allTimeTotal)} বার', 'আপনি ${BanglaUtils.toBangla(metrics.allTimeMy)} • পার্টনার ${BanglaUtils.toBangla(metrics.allTimePartner)}', p.winTie, p)),
            ],
          ),

          const SizedBox(height: 14),

          // 6. Achievement Badges Showcase
          ProCard(
            palette: p,
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('অ্যাচিভমেন্ট ব্যাজ', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: p.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: p.primary.withOpacity(0.32)),
                      ),
                      child: Text(
                        '${BanglaUtils.toBangla(unlockedCount)}/${BanglaUtils.toBangla(badges.length)} আনলকড',
                        style: TextStyle(color: p.primary, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: badges.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 0.96),
                  itemBuilder: (_, idx) {
                    final b = badges[idx];
                    return GestureDetector(
                      onTap: () => ctrl.onToast?.call('${b.title}: ${b.requirement}'),
                      child: Opacity(
                        opacity: b.unlocked ? 1.0 : 0.48,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: b.unlocked
                                ? LinearGradient(colors: [p.winMe.withOpacity(0.18), p.winMe.withOpacity(0.08)], begin: Alignment.topLeft, end: Alignment.bottomRight)
                                : null,
                            color: b.unlocked ? null : p.pillBg,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: b.unlocked ? p.winMe.withOpacity(0.45) : p.border),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(b.icon, style: const TextStyle(fontSize: 22)),
                              const SizedBox(height: 4),
                              Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: p.textPrimary, fontSize: 11, fontWeight: FontWeight.w700)),
                              Text(b.unlocked ? 'অর্জিত' : 'বাকি', style: TextStyle(color: b.unlocked ? p.winMe : p.textMuted, fontSize: 9.5, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          if (monthDaysList.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('এই মাসের প্রতিদিনের তালিকা', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ...monthDaysList.map((st) {
              final accent = st.winner == DayWinner.me
                  ? p.winMe
                  : (st.winner == DayWinner.partner ? p.winPartner : p.winTie);
              final winTag = st.winner == DayWinner.me
                  ? 'আপনি জয়ী'
                  : (st.winner == DayWinner.partner ? 'পার্টনার জয়ী' : 'সমান');
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ProCard(
                  palette: p,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 36,
                        decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(99)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(BanglaUtils.formatDateKeyBangla(st.dateKey), style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text('$winTag • মোট ${BanglaUtils.toBangla(st.total)} বার', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.border)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(BanglaUtils.toBangla(st.myCount), style: TextStyle(color: p.winMe, fontSize: 15.5, fontWeight: FontWeight.w700)),
                            Text(' : ', style: TextStyle(color: p.textMuted, fontWeight: FontWeight.w700)),
                            Text(BanglaUtils.toBangla(st.partnerCount), style: TextStyle(color: p.winPartner, fontSize: 15.5, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _roundNavArrow(IconData icon, MissYouPalette p, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: p.pillBg, shape: BoxShape.circle, border: Border.all(color: p.border)),
        child: Icon(icon, color: p.textPrimary, size: 22),
      ),
    );
  }

  Widget _miniScoreBox(String val, String label, Color col, MissYouPalette p) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: col.withOpacity(p.isLight ? 0.08 : 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: col.withOpacity(0.28)),
        ),
        child: Column(
          children: [
            Text(val, style: TextStyle(color: col, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _kpiCard(IconData icon, String title, String val, String sub, Color accent, MissYouPalette p) {
    return ProCard(
      palette: p,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withOpacity(0.30)),
                ),
                child: Icon(icon, color: accent, size: 17),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(val, style: TextStyle(color: accent, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textMuted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _legendDot(String text, Color c, MissYouPalette p) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: p.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
