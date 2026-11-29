import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/theme.dart';
import '../widgets/argon_card.dart';

// ════════════════════════════════════════════════════════════════
// LINE CHART — transparent par défaut, s'adapte au conteneur parent
// ════════════════════════════════════════════════════════════════
class ArgonLineChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final String title;
  /// ✅ Si false → pas de ArgonCard wrapper (pour le dashboard glass)
  final bool   withCard;

  const ArgonLineChart({
    super.key,
    required this.data,
    this.title    = 'Ventes de la semaine',
    this.withCard = false, // ✅ false par défaut — le parent gère le conteneur
  });

  @override
  Widget build(BuildContext context) {
    final content = _buildContent(context);
    if (!withCard) return content;
    return ArgonCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      child:   content,
    );
  }

  Widget _buildContent(BuildContext context) {
    final spots = data.asMap().entries.map((e) {
      final val = (e.value['total'] ?? 0).toDouble();
      return FlSpot(e.key.toDouble(), val);
    }).toList();

    if (spots.isEmpty) spots.add(const FlSpot(0, 0));
    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);

    // ✅ Couleurs adaptées : blanc sur fond sombre (dashboard), gris sur fond clair
    final labelColor = withCard
        ? ArgonColors.secondary
        : Colors.white.withValues(alpha: 0.5);
    final gridColor  = withCard
        ? ArgonColors.light.withValues(alpha: 0.3)
        : Colors.white.withValues(alpha: 0.1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 12),
            child: Text(
              title,
              style: TextStyle(
                color:      withCard ? ArgonColors.dark : Colors.white,
                fontSize:   13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        SizedBox(
          height: 180,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color:       gridColor,
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles:   true,
                    reservedSize: 48,
                    getTitlesWidget: (val, _) => Text(
                      _formatK(val),
                      style: TextStyle(fontSize: 9, color: labelColor),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, _) {
                      final idx = val.toInt();
                      if (idx >= 0 && idx < data.length) {
                        final jour  = data[idx]['jour']?.toString() ?? '';
                        final parts = jour.split('-');
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            parts.length >= 3
                                ? '${parts[2]}/${parts[1]}'
                                : jour,
                            style: TextStyle(
                                fontSize: 9, color: labelColor),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                topTitles:   const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              minX: 0,
              maxX: (spots.length - 1).toDouble(),
              minY: 0,
              maxY: maxY * 1.2,
              lineBarsData: [
                LineChartBarData(
                  spots:            spots,
                  isCurved:         true,
                  gradient:         ArgonColors.primaryGradient,
                  barWidth:         3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (_, __, ___, ____) =>
                        FlDotCirclePainter(
                          radius:      4,
                          color:       const Color(0xFF4F46E5),
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF4F46E5).withValues(alpha: 0.3),
                        const Color(0xFF4F46E5).withValues(alpha: 0.0),
                      ],
                      begin: Alignment.topCenter,
                      end:   Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatK(double val) {
    if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}M';
    if (val >= 1000)    return '${(val / 1000).toStringAsFixed(0)}K';
    return val.toStringAsFixed(0);
  }
}

// ════════════════════════════════════════════════════════════════
// BAR CHART
// ════════════════════════════════════════════════════════════════
class ArgonBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final String title;
  /// ✅ Si false → pas de ArgonCard wrapper (pour le dashboard glass)
  final bool   withCard;

  const ArgonBarChart({
    super.key,
    required this.data,
    this.title    = 'Top Produits',
    this.withCard = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = _buildContent(context);
    if (!withCard) return content;
    return ArgonCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      child:   content,
    );
  }

  Widget _buildContent(BuildContext context) {
    final items = data.take(5).toList();
    final maxY  = items.isEmpty
        ? 1.0
        : items
        .map((e) => (e['qte_vendue'] ?? 0).toDouble())
        .reduce((a, b) => a > b ? a : b);

    final labelColor = withCard
        ? ArgonColors.secondary
        : Colors.white.withValues(alpha: 0.5);
    final gridColor  = withCard
        ? ArgonColors.light.withValues(alpha: 0.3)
        : Colors.white.withValues(alpha: 0.1);

    final gradients = [
      ArgonColors.primaryGradient,
      ArgonColors.successGradient,
      ArgonColors.warningGradient,
      ArgonColors.infoGradient,
      ArgonColors.dangerGradient,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 12),
            child: Text(
              title,
              style: TextStyle(
                color:      withCard ? ArgonColors.dark : Colors.white,
                fontSize:   13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        SizedBox(
          height: 180,
          child: items.isEmpty
              ? Center(
            child: Text('Aucune donnée',
                style: TextStyle(color: labelColor)),
          )
              : BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY:      maxY * 1.3,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, _, rod, __) {
                    final nom = items[group.x]['nom'] ?? '';
                    return BarTooltipItem(
                      '$nom\n${rod.toY.toStringAsFixed(0)}',
                      const TextStyle(
                          color: Colors.white, fontSize: 11),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, _) {
                      final idx = val.toInt();
                      if (idx >= 0 && idx < items.length) {
                        final nom =
                            items[idx]['nom']?.toString() ?? '';
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            nom.length > 6
                                ? '${nom.substring(0, 6)}..'
                                : nom,
                            style: TextStyle(
                                fontSize: 9, color: labelColor),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles:   true,
                    reservedSize: 32,
                    getTitlesWidget: (val, _) => Text(
                      val.toStringAsFixed(0),
                      style: TextStyle(
                          fontSize: 9, color: labelColor),
                    ),
                  ),
                ),
                topTitles:   const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color:       gridColor,
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              barGroups: items.asMap().entries.map((e) {
                final val =
                (e.value['qte_vendue'] ?? 0).toDouble();
                return BarChartGroupData(
                  x: e.key,
                  barRods: [
                    BarChartRodData(
                      toY:      val,
                      gradient: gradients[e.key % gradients.length],
                      width:    20,
                      borderRadius: const BorderRadius.only(
                        topLeft:  Radius.circular(6),
                        topRight: Radius.circular(6),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════
// PIE CHART — inchangé
// ════════════════════════════════════════════════════════════════
class ArgonPieChart extends StatefulWidget {
  final List<Map<String, dynamic>> data;
  final String title;

  const ArgonPieChart({
    super.key,
    required this.data,
    this.title = 'Répartition',
  });

  @override
  State<ArgonPieChart> createState() => _ArgonPieChartState();
}

class _ArgonPieChartState extends State<ArgonPieChart> {
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final colors = [
      ArgonColors.primary, ArgonColors.success, ArgonColors.warning,
      ArgonColors.info,    ArgonColors.danger,   ArgonColors.secondary,
    ];
    final total = widget.data.fold<double>(
        0, (sum, e) => sum + (e['value'] ?? 0).toDouble());

    return ArgonCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: ArgonTextStyles.heading3),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 120, height: 120,
                child: PieChart(
                  PieChartData(
                    pieTouchData: PieTouchData(
                      touchCallback: (_, resp) {
                        setState(() {
                          _touched = resp?.touchedSection
                              ?.touchedSectionIndex ??
                              -1;
                        });
                      },
                    ),
                    sections: widget.data.asMap().entries.map((e) {
                      final isTouched = e.key == _touched;
                      final val   = (e.value['value'] ?? 0).toDouble();
                      final pct   = total > 0 ? (val / total * 100) : 0;
                      final color = e.value['color'] as Color? ??
                          colors[e.key % colors.length];
                      return PieChartSectionData(
                        color:  color,
                        value:  val,
                        title:  '${pct.toStringAsFixed(0)}%',
                        radius: isTouched ? 55 : 48,
                        titleStyle: const TextStyle(
                          fontSize:   10,
                          fontWeight: FontWeight.w600,
                          color:      Colors.white,
                        ),
                      );
                    }).toList(),
                    centerSpaceRadius: 28,
                    sectionsSpace:     2,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: widget.data.asMap().entries.map((e) {
                    final color = e.value['color'] as Color? ??
                        colors[e.key % colors.length];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Container(
                            width: 10, height: 10,
                            decoration: BoxDecoration(
                                color: color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              e.value['label']?.toString() ?? '',
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: ArgonColors.secondary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}