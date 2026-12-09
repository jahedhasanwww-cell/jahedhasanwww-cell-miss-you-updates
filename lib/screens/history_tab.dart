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
    final myRatio = monthTotal > 0 ? monthMyTotal / monthTotal : 0.5;
    final monthTitle = BanglaUtils.formatMonthYearBangla(_year, _month);

    final leaderText = myWins > partnerWins
        ? '$monthTitle-এ আপনি এগিয়ে (${BanglaUtils.toBangla(myWins)}-${BanglaUtils.toBangla(partnerWins)} দিন)'
        : (partnerWins > myWins
            ? '$monthTitle-এ ${ctrl.partnerName} এগিয়ে (${BanglaUtils.toBangla(partnerWins)}-${BanglaUtils.toBangla(myWins)} দিন)'
            : '$monthTitle-এ সমানে সমান (${BanglaUtils.toBangla(myWins)}-${BanglaUtils.toBangla(partnerWins)} দিন)');

    final selectedStat = ctrl.dailyStatsMap[_selectedDateKey];
    final firstDay = DateTime(_year, _month, 1);
    final startOffset = firstDay.weekday % 7;
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final totalCells = ((startOffset + daysInMonth + 6) ~/ 7) * 7;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('হিস্টোরি ও ক্যালেন্ডার', style: TextStyle(color: p.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('প্রতিদিনের বিজয়ী, মাসিক স্কোর ও ভালোবাসার পরিসংখ্যান', style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
          if (anniv != null) ...[
            const SizedBox(height: 14),
            ProCard(
              palette: p,
              tint: p.primary,
              child: Row(
                children: [
                  const Text('💍', style: TextStyle(fontSize: 26)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('আমাদের বিশেষ দিন', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 14.5)),
                        Text(anniv.durationLine, style: TextStyle(color: p.primary, fontWeight: FontWeight.w600, fontSize: 12.5)),
                        Text(anniv.nextMilestone, style: TextStyle(color: p.textSecondary, fontSize: 11.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          ProCard(
            palette: p,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
                  child: Text(leaderText, textAlign: TextAlign.center, style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _miniScoreBox('${BanglaUtils.toBangla(myWins)} দিন', 'আপনার জয়', p.winMe, p),
                    const SizedBox(width: 8),
                    _miniScoreBox('${BanglaUtils.toBangla(partnerWins)} দিন', ctrl.partnerName, p.winPartner, p),
                    const SizedBox(width: 8),
                    _miniScoreBox('${BanglaUtils.toBangla(ties)} দিন', 'ড্র হয়েছে', p.winTie, p),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('আপনি: ${BanglaUtils.toBangla(monthMyTotal)} বার', style: TextStyle(color: p.winMe, fontSize: 12, fontWeight: FontWeight.w700)),
                    Text('${ctrl.partnerName}: ${BanglaUtils.toBangla(monthPartnerTotal)} বার', style: TextStyle(color: p.winPartner, fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(value: myRatio.clamp(0.0, 1.0), minHeight: 7, backgroundColor: p.winPartner.withOpacity(0.35), color: p.winMe),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ProCard(
            palette: p,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(onPressed: () => _shiftMonth(-1), icon: Icon(Icons.chevron_left_rounded, color: p.textPrimary), style: IconButton.styleFrom(backgroundColor: p.pillBg)),
                    Text(monthTitle, style: TextStyle(color: p.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                    IconButton(onPressed: () => _shiftMonth(1), icon: Icon(Icons.chevron_right_rounded, color: p.textPrimary), style: IconButton.styleFrom(backgroundColor: p.pillBg)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(children: _weekDays.map((w) => Expanded(child: Text(w, textAlign: TextAlign.center, style: TextStyle(color: p.textMuted, fontSize: 11, fontWeight: FontWeight.w700)))).toList()),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: totalCells,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 5, crossAxisSpacing: 5, childAspectRatio: 0.92),
                  itemBuilder: (_, idx) {
                    final dayNum = idx - startOffset + 1;
                    if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox.shrink();
                    final dKey = '${_year.toString().padLeft(4, '0')}-${_month.toString().padLeft(2, '0')}-${dayNum.toString().padLeft(2, '0')}';
                    final st = ctrl.dailyStatsMap[dKey];
                    final isToday = dKey == ctrl.clock.todayKey;
                    final isSelected = dKey == _selectedDateKey;

                    Color fill = p.pillBg;
                    Color stroke = p.border;
                    Color subColor = p.textMuted;
                    String badge = '';

                    if (isToday) {
                      fill = p.primary.withOpacity(0.18);
                      stroke = p.primary;
                      subColor = p.primary;
                      badge = (st != null && st.total > 0) ? '${BanglaUtils.toBangla(st.myCount)}-${BanglaUtils.toBangla(st.partnerCount)}' : 'আজ';
                    } else if (st != null && st.total > 0) {
                      badge = '${BanglaUtils.toBangla(st.myCount)}-${BanglaUtils.toBangla(st.partnerCount)}';
                      if (st.winner == DayWinner.me) {
                        fill = p.winMe.withOpacity(0.18);
                        stroke = p.winMe.withOpacity(0.5);
                        subColor = p.winMe;
                      } else if (st.winner == DayWinner.partner) {
                        fill = p.winPartner.withOpacity(0.18);
                        stroke = p.winPartner.withOpacity(0.5);
                        subColor = p.winPartner;
                      } else {
                        fill = p.winTie.withOpacity(0.18);
                        stroke = p.winTie.withOpacity(0.5);
                        subColor = p.winTie;
                      }
                    }

                    return GestureDetector(
                      onTap: () => setState(() => _selectedDateKey = dKey),
                      child: Container(
                        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(11), border: Border.all(color: isSelected ? p.textPrimary : stroke, width: isSelected ? 1.6 : 1)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(BanglaUtils.toBangla(dayNum), style: TextStyle(color: (isToday || (st != null && st.total > 0) || isSelected) ? p.textPrimary : p.textMuted, fontSize: 12, fontWeight: FontWeight.w700)),
                            if (badge.isNotEmpty) Text(badge, maxLines: 1, style: TextStyle(color: subColor, fontSize: 8.5, fontWeight: FontWeight.w700)),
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
                    _legendDot('আপনি জিতেছেন', p.winMe, p),
                    _legendDot('পার্টনার জিতেছে', p.winPartner, p),
                    _legendDot('ড্র', p.winTie, p),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ProCard(
            palette: p,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(BanglaUtils.formatDateKeyBangla(_selectedDateKey), style: TextStyle(color: p.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  selectedStat == null || selectedStat.total == 0
                      ? 'এই তারিখে কোনো মিস ইউ রেকর্ড নেই।'
                      : 'আপনি: ${BanglaUtils.toBangla(selectedStat.myCount)} বার • ${ctrl.partnerName}: ${BanglaUtils.toBangla(selectedStat.partnerCount)} বার (মোট ${BanglaUtils.toBangla(selectedStat.total)} বার)',
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _kpiCard('ভালোবাসার স্ট্রিক', '${BanglaUtils.toBangla(metrics.currentStreak)} দিন', 'সর্বোচ্চ: ${BanglaUtils.toBangla(metrics.bestStreak)} দিন', p.primary, p)),
              const SizedBox(width: 10),
              Expanded(child: _kpiCard('সেরা রেকর্ড দিন', '${BanglaUtils.toBangla(metrics.bestDay?.total ?? 0)} বার', metrics.bestDay != null ? BanglaUtils.formatDateKeyBangla(metrics.bestDay!.dateKey) : 'কোনো রেকর্ড নেই', p.winMe, p)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _kpiCard('দৈনিক গড়', '${BanglaUtils.toBangla(metrics.dailyAvg.toStringAsFixed(1))} বার', 'সক্রিয় দিন: ${BanglaUtils.toBangla(metrics.activeDays)}', p.secondary, p)),
              const SizedBox(width: 10),
              Expanded(child: _kpiCard('সর্বমোট স্কোর', '${BanglaUtils.toBangla(metrics.allTimeTotal)} বার', 'আপনি ${BanglaUtils.toBangla(metrics.allTimeMy)} • পার্টনার ${BanglaUtils.toBangla(metrics.allTimePartner)}', p.winTie, p)),
            ],
          ),
          const SizedBox(height: 14),
          ProCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('অ্যাচিভমেন্ট ব্যাজ', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                    Text('${BanglaUtils.toBangla(unlockedCount)}/${BanglaUtils.toBangla(badges.length)} আনলকড', style: TextStyle(color: p.primary, fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: badges.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.0),
                  itemBuilder: (_, idx) {
                    final b = badges[idx];
                    return GestureDetector(
                      onTap: () => ctrl.onToast?.call('${b.title}: ${b.requirement}'),
                      child: Opacity(
                        opacity: b.unlocked ? 1.0 : 0.48,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: b.unlocked ? p.winMe.withOpacity(0.14) : p.pillBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: b.unlocked ? p.winMe.withOpacity(0.45) : p.border),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(b.icon, style: const TextStyle(fontSize: 22)),
                              const SizedBox(height: 4),
                              Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: p.textPrimary, fontSize: 11, fontWeight: FontWeight.w700)),
                              Text(b.unlocked ? 'আনলকড' : 'লকড', style: TextStyle(color: b.unlocked ? p.winMe : p.textMuted, fontSize: 9.5, fontWeight: FontWeight.w600)),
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
            const SizedBox(height: 16),
            Text('এই মাসের প্রতিদিনের তালিকা', style: TextStyle(color: p.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...monthDaysList.map((st) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ProCard(
                    palette: p,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(BanglaUtils.formatDateKeyBangla(st.dateKey), style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
                            Text('মোট ${BanglaUtils.toBangla(st.total)} বার', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                          ],
                        ),
                        Row(
                          children: [
                            Text(BanglaUtils.toBangla(st.myCount), style: TextStyle(color: p.winMe, fontSize: 16, fontWeight: FontWeight.w700)),
                            Text('  —  ', style: TextStyle(color: p.textMuted)),
                            Text(BanglaUtils.toBangla(st.partnerCount), style: TextStyle(color: p.winPartner, fontSize: 16, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _miniScoreBox(String val, String label, Color col, MissYouPalette p) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
        child: Column(
          children: [
            Text(val, style: TextStyle(color: col, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textSecondary, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _kpiCard(String title, String val, String sub, Color accent, MissYouPalette p) {
    return ProCard(
      palette: p,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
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
        Text(text, style: TextStyle(color: p.textSecondary, fontSize: 11)),
      ],
    );
  }
}
