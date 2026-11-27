import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/toast.dart';
import '../../../shared/widgets/mlf_widgets.dart';
import '../../questions/data/questions_models.dart';
import '../../questions/data/questions_providers.dart';
import '../data/quiz_providers.dart';

/// 刷题配置：题型数量 + 行业 / 技能方向 / 难度筛选。
///
/// 组卷在服务端完成，库存不足时按实际数量降级；试卷生成后进入答题页。
class QuizSetupScreen extends ConsumerStatefulWidget {
  const QuizSetupScreen({super.key});

  @override
  ConsumerState<QuizSetupScreen> createState() => _QuizSetupScreenState();
}

class _QuizSetupScreenState extends ConsumerState<QuizSetupScreen> {
  int _single = 10;
  int _multi = 5;
  int _judge = 5;

  String? _industry;
  int? _skillFamilyId;
  String? _difficulty;

  List<NameCountOption> _industries = const [];
  List<SkillFamilyOption> _skills = const [];
  List<String> _difficulties = const [];

  bool _creating = false;

  int get _total => _single + _multi + _judge;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    try {
      final options = await ref
          .read(questionsApiProvider)
          .options();
      if (!mounted) return;
      setState(() {
        _industries = options.industries;
        _skills = options.skillFamilies;
        _difficulties = options.difficulties;
      });
    } catch (_) {
      // 筛选项加载失败不阻断组卷：后端按「不限」处理
    }
  }

  /// 切换行业：技能方向与难度按行业重新统计，并清空已选技能方向。
  Future<void> _onIndustryChanged(String? value) async {
    setState(() {
      _industry = value;
      _skillFamilyId = null;
    });
    try {
      final options = await ref.read(questionsApiProvider).options(industry: value);
      if (!mounted) return;
      setState(() {
        _skills = options.skillFamilies;
        _difficulties = options.difficulties;
      });
    } catch (_) {
      // 刷新失败保留旧选项，用户仍可开始刷题
    }
  }

  Future<void> _start() async {
    if (_total < 1) {
      showToast(context, '请至少选择 1 道题');
      return;
    }
    if (_total > 50) {
      showToast(context, '单次组卷总题量不能超过 50 题');
      return;
    }
    setState(() => _creating = true);
    try {
      final paper = await ref.read(quizApiProvider).createPaper(
            singleCount: _single,
            multiCount: _multi,
            judgeCount: _judge,
            industry: _industry,
            skillFamilyId: _skillFamilyId,
            difficulty: _difficulty,
          );
      if (!mounted) return;
      context.push('/questions/quiz/solve/${paper.paperId}');
    } catch (e) {
      if (mounted) showToast(context, '$e');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('题库刷题'),
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          const Text(
            '从笔试题库随机抽题组成一份试卷，交卷后统一判分并给出解析',
            style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.6),
          ),
          const SizedBox(height: 16),
          MlfCard(
            child: Column(
              children: [
                _countRow('单选题', _single, (v) => setState(() => _single = v)),
                const Divider(height: 22, color: AppColors.line),
                _countRow('多选题', _multi, (v) => setState(() => _multi = v)),
                const Divider(height: 22, color: AppColors.line),
                _countRow('判断题', _judge, (v) => setState(() => _judge = v)),
                const Divider(height: 22, color: AppColors.line),
                Row(
                  children: [
                    const Text('合计', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(
                      '$_total 题',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: _total > 50 ? AppColors.danger : AppColors.blue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MlfCard(
            child: Column(
              children: [
                _dropdown<String>(
                  label: '行业',
                  value: _industry,
                  hint: '不限',
                  items: _industries.map((e) => (value: e.name, label: e.name)).toList(),
                  onChanged: (v) => _onIndustryChanged(v),
                ),
                const SizedBox(height: 12),
                _dropdown<int>(
                  label: '技能方向',
                  value: _skillFamilyId,
                  hint: '不限',
                  items: _skills.map((e) => (value: e.id, label: e.name)).toList(),
                  onChanged: (v) => setState(() => _skillFamilyId = v),
                ),
                const SizedBox(height: 12),
                _dropdown<String>(
                  label: '难度',
                  value: _difficulty,
                  hint: '不限',
                  items: _difficulties.map((e) => (value: e, label: e)).toList(),
                  onChanged: (v) => setState(() => _difficulty = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          MlfPrimaryButton(label: '开始刷题', loading: _creating, onPressed: _creating ? null : _start),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => context.push('/questions/quiz/records'),
            child: const Text('刷题记录', style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 6),
          const Text(
            '题库库存不足时按实际数量生成；多选题需全部选对才得分',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.soft),
          ),
        ],
      ),
    );
  }

  Widget _countRow(String label, int value, ValueChanged<int> onChanged) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const Spacer(),
        IconButton(
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline, color: AppColors.blue),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        IconButton(
          onPressed: value < 20 ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline, color: AppColors.blue),
        ),
      ],
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required String hint,
    required List<({T value, String label})> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T?>(
                value: value,
                isExpanded: true,
                hint: Text(hint, style: const TextStyle(color: AppColors.soft)),
                items: [
                  DropdownMenuItem<T?>(value: null, child: Text(hint, style: const TextStyle(color: AppColors.soft))),
                  ...items.map(
                    (e) => DropdownMenuItem<T?>(
                      value: e.value,
                      child: Text(e.label, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (v) => onChanged(v),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
