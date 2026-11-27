import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../data/quiz_models.dart';
import '../data/quiz_providers.dart';

/// 刷题结果：得分、正确率、逐题对错与解析。
class QuizResultScreen extends ConsumerStatefulWidget {
  const QuizResultScreen({super.key, required this.paperId});

  final int paperId;

  @override
  ConsumerState<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends ConsumerState<QuizResultScreen> {
  QuizPaperData? _paper;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final paper = await ref.read(quizApiProvider).paper(widget.paperId);
      if (!mounted) return;
      if (!paper.submitted) {
        context.pushReplacement('/questions/quiz/solve/${paper.paperId}');
        return;
      }
      setState(() {
        _paper = paper;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  String get _durationText {
    final sec = _paper?.durationSec;
    if (sec == null) return '—';
    return '${sec ~/ 60} 分 ${sec % 60} 秒';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('刷题结果'),
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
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
    final paper = _paper!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        _scoreCard(paper),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => context.pushReplacement('/questions/quiz'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.blue,
                  side: const BorderSide(color: AppColors.blue),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text('再练一次', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: () => context.push('/questions/quiz/records'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.muted,
                  side: const BorderSide(color: AppColors.line),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text('刷题记录', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        ...paper.items.asMap().entries.map((entry) => _itemCard(entry.value, entry.key)),
      ],
    );
  }

  Widget _scoreCard(QuizPaperData paper) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.wineSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x336B001B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${paper.score}',
                style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: AppColors.wine, height: 1),
              ),
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('分', style: TextStyle(color: AppColors.wine, fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              Text(
                '交卷 ${paper.submitTime ?? '—'}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _stat('总题数', '${paper.total}'),
              _stat('答对', '${paper.correctCount}', color: AppColors.success),
              _stat('答错', '${paper.total - paper.correctCount}', color: AppColors.danger),
              _stat('用时', _durationText),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '单选 ${paper.singleCount} · 多选 ${paper.multiCount} · 判断 ${paper.judgeCount}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color ?? AppColors.ink),
          ),
        ],
      ),
    );
  }

  Widget _itemCard(QuizQuestionItem item, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
                decoration: BoxDecoration(
                  color: item.isCorrect ? AppColors.success : AppColors.danger,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Text(item.questionType, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: item.isCorrect ? AppColors.mint : const Color(0xFFFDECEF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.isCorrect ? '答对' : '答错',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: item.isCorrect ? AppColors.success : AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.content,
            style: const TextStyle(fontSize: 14.5, height: 1.6, fontWeight: FontWeight.w600, color: AppColors.ink),
          ),
          const SizedBox(height: 10),
          ...item.options.map((option) => _resultOption(item, option)),
          if (item.analysis.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F8FB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '解析：${item.analysis}',
                style: const TextStyle(fontSize: 12.5, height: 1.6, color: AppColors.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _resultOption(QuizQuestionItem item, QuizOption option) {
    final isCorrect = item.correctKeys.contains(option.key);
    final isWrongPick = !isCorrect && item.userKeys.contains(option.key);
    final Color border = isCorrect
        ? AppColors.success
        : isWrongPick
            ? AppColors.danger
            : AppColors.line;
    final Color bg = isCorrect
        ? AppColors.mint
        : isWrongPick
            ? const Color(0xFFFDECEF)
            : AppColors.white;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCorrect ? AppColors.success : (isWrongPick ? AppColors.danger : AppColors.blueSoft),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              option.key,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isCorrect || isWrongPick ? Colors.white : AppColors.blue,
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
          if (isCorrect)
            const Text('正确答案', style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w700))
          else if (isWrongPick)
            const Text('你的选择', style: TextStyle(fontSize: 11, color: AppColors.danger, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
