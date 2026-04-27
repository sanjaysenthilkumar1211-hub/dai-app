import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/behavioral_snapshot.dart';
import '../models/cognitive_result.dart';
import '../models/dai_result.dart';
import '../models/digital_personality.dart';
import '../models/prediction_result.dart';

/// Generates and shares a PDF report of the user's phone usage prediction.
class PdfReportService {
  PdfReportService._();

  static final _dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
  static final _timeFormat = DateFormat('hh:mm a');

  /// Generates a PDF report and opens the share sheet.
  static Future<void> generateAndShare({
    required PredictionResult prediction,
    DAIResult? daiResult,
    CognitiveResult? cognitiveResult,
    DigitalPersonality? personality,
    List<BehavioralSnapshot> history = const [],
  }) async {
    final pdf = pw.Document(
      title: 'DAI Predictor — Usage Pattern Report',
      author: 'DAI Predictor',
    );

    // ── Colours ──────────────────────────────────────────────
    const accent = PdfColor.fromInt(0xFF6C63FF);
    const cyan = PdfColor.fromInt(0xFF00D9FF);
    const danger = PdfColor.fromInt(0xFFFF4757);
    const warning = PdfColor.fromInt(0xFFFFBE21);
    const success = PdfColor.fromInt(0xFF2ED573);
    const darkBg = PdfColor.fromInt(0xFF1E1E2E);
    const cardBg = PdfColor.fromInt(0xFF252540);
    const textW = PdfColor.fromInt(0xFFFFFFFF);
    const textG = PdfColor.fromInt(0xFFB0B0C0);

    PdfColor riskColor(double score) {
      if (score >= 65) return danger;
      if (score >= 35) return warning;
      return success;
    }

    String riskLabel(double score) {
      if (score >= 65) return 'High';
      if (score >= 35) return 'Moderate';
      return 'Healthy';
    }

    // ── Build page ───────────────────────────────────────────
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) {
          final widgets = <pw.Widget>[];

          // Header
          widgets.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: darkBg,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DAI PREDICTOR',
                    style: pw.TextStyle(
                      color: accent,
                      fontSize: 28,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Phone Usage Pattern Report',
                    style: const pw.TextStyle(color: cyan, fontSize: 16),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Generated: ${_dateFormat.format(DateTime.now())}',
                    style: const pw.TextStyle(color: textG, fontSize: 10),
                  ),
                ],
              ),
            ),
          );
          widgets.add(pw.SizedBox(height: 20));

          // ── 2‑Hour Prediction Section ─────────────────────
          widgets.add(_sectionTitle('2-Hour Risk Forecast', accent));
          widgets.add(pw.SizedBox(height: 10));

          widgets.add(
            pw.Row(children: [
              pw.Expanded(
                child: _scoreCard(
                  'Current Risk',
                  prediction.currentRisk,
                  riskColor(prediction.currentRisk),
                  riskLabel(prediction.currentRisk),
                  cardBg,
                  textW,
                  textG,
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: _scoreCard(
                  'Predicted (2 hrs)',
                  prediction.predictedRisk2Hr,
                  riskColor(prediction.predictedRisk2Hr),
                  riskLabel(prediction.predictedRisk2Hr),
                  cardBg,
                  textW,
                  textG,
                ),
              ),
            ]),
          );
          widgets.add(pw.SizedBox(height: 12));

          // Trajectory
          final trajLabel = prediction.riskTrajectory == 'Rising'
              ? 'Going Up'
              : prediction.riskTrajectory == 'Declining'
                  ? 'Going Down'
                  : 'Staying Steady';
          final trajSymbol = prediction.riskTrajectory == 'Rising'
              ? '↑'
              : prediction.riskTrajectory == 'Declining'
                  ? '↓'
                  : '→';
          final trajColor = prediction.riskTrajectory == 'Rising'
              ? danger
              : prediction.riskTrajectory == 'Declining'
                  ? success
                  : cyan;

          widgets.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: cardBg,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(children: [
                pw.Text(trajSymbol,
                    style: pw.TextStyle(
                        color: trajColor,
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(width: 12),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Trajectory: $trajLabel',
                          style: pw.TextStyle(
                              color: trajColor,
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 13)),
                      pw.Text(
                        'Change speed: ${prediction.trendDirection > 0 ? '+' : ''}${prediction.trendDirection.toStringAsFixed(2)}',
                        style: const pw.TextStyle(color: textG, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                pw.Text(
                  'Predicted at ${_timeFormat.format(prediction.predictedAt)}',
                  style: const pw.TextStyle(color: textG, fontSize: 9),
                ),
              ]),
            ),
          );
          widgets.add(pw.SizedBox(height: 20));

          // ── DAI Score Breakdown ────────────────────────────
          if (daiResult != null) {
            widgets.add(_sectionTitle('DAI Score Breakdown', accent));
            widgets.add(pw.SizedBox(height: 10));

            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: cardBg,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(children: [
                      pw.Text(
                        'Overall DAI Score: ${daiResult.score.toStringAsFixed(1)}',
                        style: pw.TextStyle(
                          color: riskColor(daiResult.score),
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Spacer(),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: pw.BoxDecoration(
                          color: riskColor(daiResult.score),
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Text(
                          riskLabel(daiResult.score),
                          style: pw.TextStyle(
                            color: textW,
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ]),
                    pw.SizedBox(height: 10),
                    pw.Text('Unlock Count: ${daiResult.unlockCount}',
                        style: const pw.TextStyle(color: textG, fontSize: 11)),
                    pw.SizedBox(height: 10),
                    // Feature breakdown table
                    _featureTable(daiResult.featureBreakdown, textW, textG,
                        cardBg, accent),
                  ],
                ),
              ),
            );
            widgets.add(pw.SizedBox(height: 12));

            // Top apps
            if (daiResult.topApps.isNotEmpty) {
              widgets.add(
                pw.Container(
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: cardBg,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Top Apps by Opens',
                          style: pw.TextStyle(
                              color: textW,
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 13)),
                      pw.SizedBox(height: 8),
                      ...daiResult.topApps.map((app) => pw.Padding(
                            padding:
                                const pw.EdgeInsets.symmetric(vertical: 2),
                            child: pw.Row(children: [
                              pw.Expanded(
                                child: pw.Text(app.appName,
                                    style: const pw.TextStyle(
                                        color: textG, fontSize: 11)),
                              ),
                              pw.Text('${app.openCount} opens',
                                  style: const pw.TextStyle(
                                      color: cyan, fontSize: 11)),
                            ]),
                          )),
                    ],
                  ),
                ),
              );
              widgets.add(pw.SizedBox(height: 20));
            }
          }

          // ── Cognitive Strain ───────────────────────────────
          if (cognitiveResult != null) {
            widgets.add(_sectionTitle('Cognitive Strain Index', accent));
            widgets.add(pw.SizedBox(height: 10));

            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: cardBg,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(children: [
                      pw.Text(
                        'CSI: ${cognitiveResult.strainIndex.toStringAsFixed(1)}',
                        style: pw.TextStyle(
                          color: riskColor(cognitiveResult.strainIndex),
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Spacer(),
                      pw.Text(cognitiveResult.stateLabel,
                          style:
                              const pw.TextStyle(color: cyan, fontSize: 12)),
                    ]),
                    pw.SizedBox(height: 10),
                    _metricRow('Mental Fatigue',
                        cognitiveResult.mentalFatigue, textG, warning),
                    _metricRow('Attention Fragmentation',
                        cognitiveResult.attentionFragmentation, textG, danger),
                    _metricRow(
                        'Night Drift',
                        cognitiveResult.nightDrift,
                        textG,
                        const PdfColor.fromInt(0xFF9B59B6)),
                  ],
                ),
              ),
            );
            widgets.add(pw.SizedBox(height: 20));
          }

          // ── Digital Personality ────────────────────────────
          if (personality != null) {
            widgets.add(_sectionTitle('Digital Personality', accent));
            widgets.add(pw.SizedBox(height: 10));

            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: cardBg,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('${personality.emoji}  ${personality.label}',
                        style: pw.TextStyle(
                            color: textW,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 6),
                    pw.Text(personality.description,
                        style: const pw.TextStyle(color: textG, fontSize: 11)),
                  ],
                ),
              ),
            );
            widgets.add(pw.SizedBox(height: 20));
          }

          // ── Recent Score History ───────────────────────────
          if (history.isNotEmpty) {
            widgets.add(_sectionTitle('Recent Score History', accent));
            widgets.add(pw.SizedBox(height: 10));

            final recentRows = history.length > 12
                ? history.sublist(history.length - 12)
                : history;

            widgets.add(
              pw.Table(
                border: pw.TableBorder.all(color: textG, width: 0.3),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.5),
                  1: const pw.FlexColumnWidth(1),
                  2: const pw.FlexColumnWidth(1),
                  3: const pw.FlexColumnWidth(1),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: accent),
                    children: [
                      _tableHeader('Time'),
                      _tableHeader('DAI'),
                      _tableHeader('CSI'),
                      _tableHeader('Loops'),
                    ],
                  ),
                  ...recentRows.map((s) => pw.TableRow(
                        decoration:
                            const pw.BoxDecoration(color: cardBg),
                        children: [
                          _tableCell(
                              _dateFormat.format(s.timestamp), textG),
                          _tableCell(
                              s.daiScore.toStringAsFixed(1),
                              riskColor(s.daiScore)),
                          _tableCell(
                              s.cognitiveStrainIndex.toStringAsFixed(1),
                              riskColor(s.cognitiveStrainIndex)),
                          _tableCell(
                              s.compulsiveLoopScore.toStringAsFixed(2),
                              textG),
                        ],
                      )),
                ],
              ),
            );
            widgets.add(pw.SizedBox(height: 20));
          }

          // ── Mini chart (bar representation) ────────────────
          if (prediction.recentScores.isNotEmpty) {
            widgets.add(_sectionTitle('Score Trend (Visual)', accent));
            widgets.add(pw.SizedBox(height: 10));

            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: cardBg,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Column(children: [
                  ...prediction.recentScores.asMap().entries.map((e) {
                    final val = e.value.clamp(0.0, 100.0);
                    return pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                      child: pw.Row(children: [
                        pw.SizedBox(
                          width: 24,
                          child: pw.Text('${e.key + 1}',
                              style: const pw.TextStyle(
                                  color: textG, fontSize: 8)),
                        ),
                        pw.Expanded(
                          child: pw.Stack(children: [
                            pw.Container(
                              height: 10,
                              decoration: pw.BoxDecoration(
                                color: darkBg,
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                            ),
                            pw.Container(
                              height: 10,
                              width: val * 3.5, // scale to page width
                              decoration: pw.BoxDecoration(
                                color: riskColor(val),
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                            ),
                          ]),
                        ),
                        pw.SizedBox(width: 6),
                        pw.SizedBox(
                          width: 30,
                          child: pw.Text(val.toStringAsFixed(0),
                              style: pw.TextStyle(
                                  color: riskColor(val), fontSize: 8)),
                        ),
                      ]),
                    );
                  }),
                ]),
              ),
            );
            widgets.add(pw.SizedBox(height: 20));
          }

          // ── Footer ────────────────────────────────────────
          widgets.add(pw.Divider(color: textG, thickness: 0.3));
          widgets.add(pw.SizedBox(height: 8));
          widgets.add(
            pw.Text(
              'This report was generated by DAI Predictor. '
              'All data is processed on-device — nothing leaves your phone. '
              'These predictions are informational and not medical advice.',
              style: const pw.TextStyle(color: textG, fontSize: 8),
              textAlign: pw.TextAlign.center,
            ),
          );

          return widgets;
        },
      ),
    );

    // ── Save & Share ─────────────────────────────────────────
    final dir = await getApplicationDocumentsDirectory();
    final timestamp =
        DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File('${dir.path}/dai_report_$timestamp.pdf');
    await file.writeAsBytes(await pdf.save());

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'My DAI Predictor — Usage Pattern Report',
      subject: 'DAI Usage Pattern Report',
    );
  }

  // ── Helper Widgets ───────────────────────────────────────────

  static pw.Widget _sectionTitle(String text, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 4),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: color, width: 2),
        ),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: color,
          fontSize: 16,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  static pw.Widget _scoreCard(
    String label,
    double score,
    PdfColor scoreColor,
    String riskText,
    PdfColor bg,
    PdfColor textW,
    PdfColor textG,
  ) {
    final clamped = score.clamp(0.0, 100.0);
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: bg,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(children: [
        pw.Text(label,
            style: pw.TextStyle(color: textG, fontSize: 11)),
        pw.SizedBox(height: 6),
        pw.Text(clamped.toStringAsFixed(1),
            style: pw.TextStyle(
                color: scoreColor,
                fontSize: 28,
                fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Container(
          padding:
              const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: pw.BoxDecoration(
            color: scoreColor,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Text(riskText,
              style: pw.TextStyle(
                  color: textW,
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold)),
        ),
      ]),
    );
  }

  static pw.Widget _featureTable(
    Map<String, double> features,
    PdfColor textW,
    PdfColor textG,
    PdfColor bg,
    PdfColor accent,
  ) {
    final prettyNames = {
      'toggleVelocity': 'Toggle Velocity',
      'microBurstRatio': 'Micro-Burst Ratio',
      'circadianRisk': 'Circadian Risk',
      'repetitionLoopScore': 'Repetition Loop',
      'trendSlope': 'Trend Slope',
      'unlockDensity': 'Unlock Density',
    };

    return pw.Column(
      children: features.entries.map((e) {
        final name = prettyNames[e.key] ?? e.key;
        final val = e.value.clamp(0.0, 1.0);
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(children: [
            pw.SizedBox(
              width: 120,
              child: pw.Text(name,
                  style: pw.TextStyle(color: textG, fontSize: 10)),
            ),
            pw.Expanded(
              child: pw.Stack(children: [
                pw.Container(
                  height: 8,
                  decoration: pw.BoxDecoration(
                    color: bg,
                    borderRadius: pw.BorderRadius.circular(4),
                    border: pw.Border.all(color: textG, width: 0.3),
                  ),
                ),
                pw.Container(
                  height: 8,
                  width: val * 300,
                  decoration: pw.BoxDecoration(
                    color: accent,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                ),
              ]),
            ),
            pw.SizedBox(width: 8),
            pw.SizedBox(
              width: 40,
              child: pw.Text('${(e.value * 100).toStringAsFixed(0)}%',
                  style: pw.TextStyle(color: textW, fontSize: 10)),
            ),
          ]),
        );
      }).toList(),
    );
  }

  static pw.Widget _metricRow(
      String label, double value, PdfColor textG, PdfColor barColor) {
    final pct = (value * 100).clamp(0.0, 100.0);
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(children: [
        pw.SizedBox(
          width: 150,
          child: pw.Text(label,
              style: pw.TextStyle(color: textG, fontSize: 10)),
        ),
        pw.Expanded(
          child: pw.Stack(children: [
            pw.Container(
              height: 8,
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFF1E1E2E),
                borderRadius: pw.BorderRadius.circular(4),
              ),
            ),
            pw.Container(
              height: 8,
              width: value * 300,
              decoration: pw.BoxDecoration(
                color: barColor,
                borderRadius: pw.BorderRadius.circular(4),
              ),
            ),
          ]),
        ),
        pw.SizedBox(width: 8),
        pw.SizedBox(
          width: 35,
          child: pw.Text('${pct.toStringAsFixed(0)}%',
              style:
                  pw.TextStyle(color: barColor, fontSize: 10)),
        ),
      ]),
    );
  }

  static pw.Widget _tableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text,
          style: pw.TextStyle(
              color: const PdfColor.fromInt(0xFFFFFFFF),
              fontSize: 10,
              fontWeight: pw.FontWeight.bold)),
    );
  }

  static pw.Widget _tableCell(String text, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: pw.TextStyle(color: color, fontSize: 9)),
    );
  }
}
