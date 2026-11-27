import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/toast.dart';
import '../../../shared/widgets/mlf_widgets.dart';
import '../data/jobs_models.dart';
import '../data/jobs_providers.dart';
import 'apply_sheet.dart';

/// 岗位详情：信息头 + 详情卡 + 底部投递按钮。
class JobDetailScreen extends ConsumerStatefulWidget {
  const JobDetailScreen({super.key, required this.jobId, this.resumeId});

  final int jobId;

  /// 列表页当前选中的简历；为空时后端按默认简历匹配。
  final int? resumeId;

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  JobSummary? _job;
  JobMatchInfo? _match;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(jobsRepositoryProvider);
      final job = await repo.jobDetail(widget.jobId);
      JobMatchInfo? match;
      try {
        match = await repo.jobMatchDetail(
          widget.jobId,
          resumeId: widget.resumeId,
        );
      } catch (_) {
        match = null;
      }
      if (!mounted) return;
      setState(() {
        _job = job;
        _match = match;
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

  Future<void> _apply() async {
    final job = _job;
    if (job == null) return;
    final ok = await showApplySheet(context: context, job: job);
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        foregroundColor: AppColors.ink,
        title: const Text(
          '岗位详情',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: _body(),
      bottomNavigationBar: _job == null ? null : _bottomBar(_job!),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.blue),
      );
    }
    final job = _job;
    if (job == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: AppColors.muted,
                size: 34,
              ),
              const SizedBox(height: 12),
              Text(
                _error ?? '岗位加载失败',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 42,
                child: FilledButton(
                  onPressed: _load,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    '重新加载',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.blue,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          _header(job),
          const SizedBox(height: 16),
          _infoCard(job),
          // 仅展示已完成 AI 评审的岗位；未评审（pending/未进 Top10）不展示点评卡片
          if (_match != null && _match!.hasAi) ...[
            const SizedBox(height: 16),
            _aiMatchCard(_match!),
          ],
          if (job.responsibilityLines.isNotEmpty) ...[
            const SizedBox(height: 16),
            _bulletsCard('岗位职责', job.responsibilityLines),
          ],
          if (job.requirementLines.isNotEmpty) ...[
            const SizedBox(height: 16),
            _bulletsCard('任职要求', job.requirementLines),
          ],
          if (job.benefitList.isNotEmpty) ...[
            const SizedBox(height: 16),
            _benefitsCard(job.benefitList),
          ],
        ],
      ),
    );
  }

  Widget _aiMatchCard(JobMatchInfo match) {
    const dimensionLabels = {
      'skills': '技能',
      'experience': '经验',
      'education': '学历',
      'location': '地点',
      'potential': '潜力',
    };
    const dimensionMax = {
      'skills': 40,
      'experience': 25,
      'education': 10,
      'location': 10,
      'potential': 15,
    };
    final ruleReasons = match.matchReasons
        .where((e) => !e.startsWith('【LLM】'))
        .toList();
    return MlfCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'AI 匹配点评',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              if (match.hasLevel)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: match.matchLevel == '高'
                        ? const Color(0x146B001B)
                        : const Color(0x0F002B99),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    match.levelText,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: match.matchLevel == '高'
                          ? AppColors.wine
                          : AppColors.blue,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            match.aiReason,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              height: 1.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (match.aiDimensions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in match.aiDimensions.entries)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x0F002B99),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${dimensionLabels[entry.key] ?? entry.key} '
                      '${_dimensionValue(entry.value, dimensionMax[entry.key])}',
                      style: const TextStyle(
                        color: AppColors.blue,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (match.aiEvidence.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              '评分依据',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            for (final evidence in match.aiEvidence)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '· $evidence',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
          ],
          if (match.missingSkills.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              '待补技能',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final skill in match.missingSkills)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x0F6B001B),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      skill,
                      style: const TextStyle(
                        color: AppColors.wine,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (match.aiRisk.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '风险提示：${match.aiRisk}',
              style: const TextStyle(
                color: AppColors.wine,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
          if (ruleReasons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '规则依据 · ${ruleReasons.join('／')}',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10.5,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 维度展示：模型可能返回权重分（如 35/40），也可能返回百分制，统一换算到权重上限。
  String _dimensionValue(num value, int? max) {
    final limit = max ?? 100;
    if (value > limit) {
      return '${(value / 100 * limit).toStringAsFixed(0)}/$limit';
    }
    return '${value.toStringAsFixed(0)}/$limit';
  }

  Widget _header(JobSummary job) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            job.jobName,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.business_outlined,
                size: 15,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  job.tenantName.isEmpty ? '未知企业' : job.tenantName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 15,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  job.workLocation.isEmpty ? '地点面议' : job.workLocation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoCard(JobSummary job) {
    return MlfCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '岗位信息',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          _row('行业', job.industry.isEmpty ? '不限' : job.industryText),
          _row('薪资', job.salaryText),
          _row(
            '招聘人数',
            job.recruitCount == null || job.recruitCount! <= 0
                ? '若干'
                : '${job.recruitCount} 人',
          ),
          _row('工作地点', job.workLocation.isEmpty ? '面议' : job.workLocation),
          _row('学历要求', job.education.isEmpty ? '不限' : job.education),
          _row('经验要求', job.workYears.isEmpty ? '不限' : job.workYears),
          if (job.jobType.isNotEmpty) _row('工作性质', job.jobType),
          _row('发布时间', job.publishDate.isEmpty ? '-' : job.publishDate),
          _row('岗位状态', job.applied ? '已投递' : '在招', last: true),
        ],
      ),
    );
  }

  /// 分点列表卡片（岗位职责 / 任职要求）
  Widget _bulletsCard(String title, List<String> items) {
    return MlfCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 7, right: 8),
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.blue,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      items[i],
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        height: 1.65,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// 福利标签卡片
  Widget _benefitsCard(List<String> items) {
    return MlfCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '福利亮点',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in items)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x12186F45),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item,
                    style: const TextStyle(
                      color: AppColors.success,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool last = false}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!last) const Divider(height: 1, color: AppColors.line),
      ],
    );
  }

  Widget _bottomBar(JobSummary job) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: job.applied
            ? Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '你已投递该岗位，请耐心等待企业查看',
                      style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => showToast(context, '可在「我的投递」中撤回'),
                    child: const Text(
                      '我的投递',
                      style: TextStyle(
                        color: AppColors.blue,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              )
            : MlfPrimaryButton(label: '投递简历', onPressed: _apply),
      ),
    );
  }
}
