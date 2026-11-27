import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../data/quiz_models.dart';
import '../data/quiz_providers.dart';

/// 刷题记录：未交卷可继续作答，已交卷可回看结果。
class QuizRecordsScreen extends ConsumerStatefulWidget {
  const QuizRecordsScreen({super.key});

  @override
  ConsumerState<QuizRecordsScreen> createState() => _QuizRecordsScreenState();
}

class _QuizRecordsScreenState extends ConsumerState<QuizRecordsScreen> {
  static const int _pageSize = 10;

  final _scroll = ScrollController();
  final List<QuizRecordItem> _items = [];

  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      _load();
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    if (!reset && !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _page = 1;
        _hasMore = true;
        _items.clear();
      }
    });
    try {
      final (rows, total) = await ref.read(quizApiProvider).records(
            pageNum: _page,
            pageSize: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _items.addAll(rows);
        _hasMore = _items.length < total;
        _page += 1;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openRecord(QuizRecordItem record) {
    if (record.submitted) {
      context.push('/questions/quiz/result/${record.id}');
    } else {
      context.push('/questions/quiz/solve/${record.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('刷题记录'),
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: _body(),
      ),
    );
  }

  Widget _body() {
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error != null) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Center(child: Text(_error!, style: const TextStyle(color: AppColors.muted))),
          const SizedBox(height: 12),
          Center(child: TextButton(onPressed: () => _load(reset: true), child: const Text('重试'))),
        ],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 140),
          Center(child: Text('还没有刷题记录，去练一组吧', style: TextStyle(color: AppColors.muted))),
        ],
      );
    }
    return ListView.separated(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      itemCount: _items.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        if (index == _items.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: _loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(
                      _hasMore ? '' : '没有更多了',
                      style: const TextStyle(fontSize: 12, color: AppColors.soft),
                    ),
            ),
          );
        }
        return _recordCard(_items[index]);
      },
    );
  }

  Widget _recordCard(QuizRecordItem record) {
    final time = record.submitTime ?? record.createTime ?? '—';
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _openRecord(record),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '单 ${record.singleCount} · 多 ${record.multiCount} · 判 ${record.judgeCount}',
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: record.submitted ? AppColors.mint : const Color(0xFFFFF4E6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          record.submitted ? '已交卷' : '未交卷',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: record.submitted ? AppColors.success : const Color(0xFFB26A00),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$time · 共 ${record.totalCount} 题',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (record.submitted)
              Text(
                '${record.score} 分',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.wine),
              ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 20, color: AppColors.soft),
          ],
        ),
      ),
    );
  }
}
