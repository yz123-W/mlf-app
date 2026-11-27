import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/toast.dart';
import '../data/quiz_models.dart';
import '../data/quiz_providers.dart';

/// 刷题答题页：单选 / 多选 / 判断作答，答题卡跳转，交卷后跳结果页。
class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key, required this.paperId});

  final int paperId;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  QuizPaperData? _paper;
  String? _error;
  bool _loading = true;
  bool _submitting = false;

  final Map<int, Set<String>> _answers = {};
  final Map<int, GlobalKey> _keys = {};

  Timer? _ticker;
  DateTime? _startedAt;
  int _elapsed = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final paper = await ref.read(quizApiProvider).paper(widget.paperId);
      if (!mounted) return;
      if (paper.submitted) {
        context.pushReplacement('/questions/quiz/result/${paper.paperId}');
        return;
      }
      setState(() {
        _paper = paper;
        _loading = false;
        _answers.clear();
        _keys.clear();
        for (final item in paper.items) {
          _answers[item.questionId] = <String>{};
          _keys[item.questionId] = GlobalKey();
        }
      });
      _startTimer();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  void _startTimer() {
    _ticker?.cancel();
    _startedAt = DateTime.now();
    _elapsed = 0;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed += 1);
    });
  }

  int get _answeredCount =>
      _answers.values.where((keys) => keys.isNotEmpty).length;

  String get _elapsedText {
    final m = (_elapsed ~/ 60).toString().padLeft(2, '0');
    final s = (_elapsed % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _pick(QuizQuestionItem item, String key) {
    final current = _answers[item.questionId] ?? <String>{};
    setState(() {
      if (item.isMulti) {
        final next = {...current};
        next.contains(key) ? next.remove(key) : next.add(key);
        _answers[item.questionId] = next;
      } else {
        _answers[item.questionId] = {key};
      }
    });
  }

  void _openAnswerCard() {
    final items = _paper?.items ?? const <QuizQuestionItem>[];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('答题卡', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.4,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, index) {
                    final item = items[index];
                    final answered = (_answers[item.questionId] ?? const <String>{}).isNotEmpty;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        final key = _keys[item.questionId]?.currentContext;
                        if (key != null) {
                          Scrollable.ensureVisible(key, duration: const Duration(milliseconds: 260));
                        }
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: answered ? AppColors.blue : AppColors.blueSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: answered ? Colors.white : AppColors.blue,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    final total = _paper?.items.length ?? 0;
    if (total == 0) return;
    final unanswered = total - _answeredCount;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('交卷确认'),
        content: Text(unanswered > 0 ? '还有 $unanswered 题未作答，确认交卷？' : '确认交卷？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('确认交卷')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _submitting = true);
    try {
      final answers = (_paper?.items ?? const <QuizQuestionItem>[])
          .map((item) => {
                'questionId': item.questionId,
                'keys': (_answers[item.questionId] ?? const <String>{}).toList(),
              })
          .where((item) => (item['keys'] as List).isNotEmpty)
          .toList();
      final duration = _startedAt == null
          ? null
          : DateTime.now().difference(_startedAt!).inSeconds;
      final paper = await ref.read(quizApiProvider).submitPaper(
            widget.paperId,
            durationSec: duration,
            answers: answers,
          );
      if (!mounted) return;
      _ticker?.cancel();
      context.pushReplacement('/questions/quiz/result/${paper.paperId}');
    } catch (e) {
      if (mounted) showToast(context, '$e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _paper?.items.length ?? 0;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('刷题'),
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        actions: [
          Center(
            child: Text(
              _elapsedText,
              style: const TextStyle(fontSize: 13, color: AppColors.muted, fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(
            onPressed: _submitting || _paper == null ? null : _submit,
            child: Text(
              _submitting ? '交卷中' : '交卷',
              style: const TextStyle(color: AppColors.blue, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      body: _body(),
      bottomNavigationBar: _paper == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
                child: Row(
                  children: [
                    Text(
                      '已答 $_answeredCount / $total',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted, fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _openAnswerCard,
                      icon: const Icon(Icons.grid_view_rounded, size: 18, color: AppColors.blue),
                      label: const Text('答题卡', style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            TextButton(onPressed: _load, child: const Text('重试')),
          ],
        ),
      );
    }
    final items = _paper?.items ?? const <QuizQuestionItem>[];
    if (items.isEmpty) {
      return const Center(child: Text('试卷为空', style: TextStyle(color: AppColors.muted)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, index) => _questionCard(items[index], index),
    );
  }

  Widget _questionCard(QuizQuestionItem item, int index) {
    final selected = _answers[item.questionId] ?? const <String>{};
    return Container(
      key: _keys[item.questionId],
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.blue, shape: BoxShape.circle),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.questionType,
                  style: const TextStyle(color: AppColors.blue, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
              if (item.isMulti) ...[
                const SizedBox(width: 6),
                const Text('全选对才得分', style: TextStyle(fontSize: 10.5, color: AppColors.soft)),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.content,
            style: const TextStyle(fontSize: 15, height: 1.65, fontWeight: FontWeight.w600, color: AppColors.ink),
          ),
          const SizedBox(height: 12),
          ...item.options.map((option) => _optionRow(item, option, selected.contains(option.key))),
        ],
      ),
    );
  }

  Widget _optionRow(QuizQuestionItem item, QuizOption option, bool selected) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _pick(item, option.key),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.blueSoft : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? AppColors.blue : AppColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.blue : AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  option.key,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : AppColors.blue,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  option.text,
                  style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.ink),
                ),
              ),
              if (selected) const Icon(Icons.check_circle, size: 18, color: AppColors.blue),
            ],
          ),
        ),
      ),
    );
  }
}
