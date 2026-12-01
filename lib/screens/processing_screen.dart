import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../models/api_models.dart';
import '../models/report_record.dart';
import '../services/api_service.dart';
import '../services/history_db.dart';
import '../services/services.dart';
import '../widgets/common.dart';
import 'diet_screen.dart';
import 'results_screen.dart';
import 'review_screen.dart';

/// Upload -> read (OCR) -> [check results only if something is uncertain] -> interpret -> save to history -> show.
class ProcessingScreen extends StatefulWidget {
  final Uint8List bytes;
  final String filename;
  final bool foodMode; // "Food for me": show the food page instead of the results page
  const ProcessingScreen({super.key, required this.bytes, required this.filename, this.foodMode = false});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _SlowException implements Exception {}

class _NothingReadException implements Exception {}

class _ProcessingScreenState extends State<ProcessingScreen> {
  late String _message = S.t('proc_upload', Services.lang);
  double _progress = 0.03;
  String? _error;
  String? _jobId;
  bool _finished = false;
  bool _cancelled = false;
  int _blips = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _cancelled = true;
    final id = _jobId;
    if (id != null && !_finished) {
      Services.api.deleteJob(id).catchError((_) {}); // privacy: never leave a report on the server
    }
    super.dispose();
  }

  /// Polls the server every 2 seconds until the job reaches [target]. Returns null if the screen was closed.
  Future<JobStatus?> _poll(String id, String target, {required double from, required double to}) async {
    final deadline = DateTime.now().add(const Duration(minutes: 12));
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted || _cancelled) return null;
      JobStatus job;
      try {
        job = await Services.api.getJob(id);
        _blips = 0;
      } on ApiException catch (e) {
        // A short Wi-Fi drop should not throw away a report that is still being read: allow a few failed checks in a row.
        if ((e.kind == ApiErrorKind.unreachable || e.kind == ApiErrorKind.timeout) && ++_blips < 4) continue;
        rethrow;
      }
      if (!mounted || _cancelled) return null;
      setState(() {
        _progress = from + (to - from) * (job.progress.clamp(0, 100) / 100);
        if (job.message.isNotEmpty) _message = job.message;
      });
      if (job.status == 'error') {
        throw ApiException(job.error.isNotEmpty ? job.error : 'Something went wrong while reading your report.',
            kind: job.error.isNotEmpty ? ApiErrorKind.detail : ApiErrorKind.unexpected);
      }
      if (job.status == target) return job;
    }
    throw _SlowException();
  }

  List<Map<String, dynamic>> _rowsOf(Map<String, dynamic> extraction) =>
      (extraction['results'] as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  /// Only ask the user to check when something looks uncertain.
  bool _needsReview(List<Map<String, dynamic>> rows, PatientInfo patient, List unmatched) =>
      rows.any((r) => r['needs_verify'] == true) || patient.sex == null || unmatched.isNotEmpty;

  Future<void> _run() async {
    try {
      final lang = Services.lang;
      final started = await Services.api.upload(widget.bytes, widget.filename, lang);
      _jobId = started.jobId;
      if (!mounted) return;

      final extracted = await _poll(started.jobId, 'needs_review', from: 0.05, to: 0.6);
      if (extracted == null || extracted.extraction == null) return;
      final extraction = extracted.extraction!;
      var rows = _rowsOf(extraction);
      if (rows.isEmpty) throw _NothingReadException();
      var patient = PatientInfo.fromJson(extraction['patient']);
      final unmatched = (extraction['unmatched_lines'] as List? ?? const []);

      if (_needsReview(rows, patient, unmatched)) {
        setState(() => _message = S.t('proc_check_read', lang));
        final outcome = await Navigator.of(context).push<ReviewOutcome>(
          MaterialPageRoute(builder: (_) => ReviewScreen(extraction: extraction)),
        );
        if (!mounted) return;
        if (outcome == null) {
          Navigator.of(context).pop(); // user backed out; dispose() deletes the job
          return;
        }
        rows = outcome.rows;
        patient = outcome.patient;
      }

      setState(() {
        _message = S.t('proc_checking', lang);
        _progress = 0.62;
      });
      await Services.api.interpret(started.jobId, rows, patient.toJson(), lang);
      final done = await _poll(started.jobId, 'done', from: 0.62, to: 1.0);
      if (done == null || done.interpretation == null) return;

      final interp = Interpretation.fromJson(done.interpretation!);
      final saved = Map<String, dynamic>.from(extraction);
      saved['results'] = rows;
      saved['patient'] = patient.toJson();
      final record = ReportRecord(createdAt: DateTime.now(), reportDate: patient.reportDate, lang: lang, extraction: saved);
      record.setJson(lang, jsonEncode(done.interpretation));
      record.refreshSummary(interp);
      record.id = await HistoryDb.insert(record);

      _finished = true;
      Services.api.deleteJob(started.jobId).catchError((_) {});
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => widget.foodMode ? DietScreen(record: record) : ResultsScreen(record: record),
      ));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.text(Services.lang));
    } on _SlowException {
      if (mounted) setState(() => _error = S.t('err_slow', Services.lang));
    } on _NothingReadException {
      if (mounted) setState(() => _error = S.t('err_readfail', Services.lang));
    } catch (_) {
      if (mounted) setState(() => _error = S.t('err_unexpected', Services.lang));
    }
  }

  /// Start again from the beginning with the same file (the server job of the failed attempt is deleted first).
  void _retry() {
    final old = _jobId;
    if (old != null) Services.api.deleteJob(old).catchError((_) {});
    setState(() {
      _error = null;
      _jobId = null;
      _progress = 0.03;
      _blips = 0;
      _message = S.t('proc_upload', Services.lang);
    });
    _run();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        AppHeader(title: S.t('proc_title', Services.lang), onBack: () => Navigator.of(context).pop()),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: _error != null ? _errorView() : _progressView(),
          ),
        ),
      ]),
    );
  }

  Widget _progressView() {
    final percent = (_progress * 100).clamp(0, 100).round();
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      SizedBox(
        width: 168,
        height: 168,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: _progress.clamp(0.0, 1.0),
              strokeWidth: 12,
              backgroundColor: AppColors.primarySoft,
              color: AppColors.primary,
            ),
          ),
          Text('$percent%', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.ink)),
        ]),
      ),
      const SizedBox(height: 26),
      Text(_message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
      const SizedBox(height: 10),
      Text(S.t('proc_wait', Services.lang),
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: AppColors.muted, height: 1.4)),
      const SizedBox(height: 22),
      OutlinedButton(
        style: OutlinedButton.styleFrom(shape: const StadiumBorder(), side: const BorderSide(color: AppColors.primary, width: 1.2)),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(S.t('cancel', Services.lang)),
      ),
    ]);
  }

  Widget _errorView() {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline_rounded, size: 64, color: AppColors.redBorder),
      const SizedBox(height: 20),
      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.ink, height: 1.4)),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: _retry, child: Text(S.t('retry', Services.lang))),
      const SizedBox(height: 10),
      OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(S.t('go_back', Services.lang))),
    ]);
  }
}
