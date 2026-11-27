/// 岗位 / 投递 / 邀约数据模型。
///
/// 契约来源：`mlf-stu` 的 `StudentJobController`(`/interview/job/*`)、
/// `StudentInviteController`(`/interview/invite/*`)、`StudentResumeController`(`/interview/resume/*`)。
library;

/// 在招岗位（`/interview/job/list`、`/interview/job/{id}`）。
class JobSummary {
  const JobSummary({
    required this.id,
    this.tenantId = 0,
    this.jobName = '',
    this.industry = '',
    this.tenantName = '',
    this.workLocation = '',
    this.recruitCount,
    this.publishDate = '',
    this.status = '',
    this.applied = false,
    this.applyStatus = '',
    this.recommended = 0,
    this.salaryMin,
    this.salaryMax,
    this.salaryMonths,
    this.salaryTextRaw = '',
    this.workYears = '',
    this.education = '',
    this.jobType = '',
    this.responsibility = '',
    this.requirement = '',
    this.benefits = '',
    this.remark = '',
  });

  final int id;
  final int tenantId;
  final String jobName;
  final String industry;

  /// 企业名称（联表 sys_tenant）。
  final String tenantName;
  final String workLocation;
  final int? recruitCount;

  /// 发布时间（后端为字符串日期）。
  final String publishDate;

  /// 岗位状态（0=在招 等，回退显示原码）。
  final String status;

  /// 当前学生是否已投递。
  final bool applied;

  /// 投递状态（后端回显）。
  final String applyStatus;

  /// 与默认目标岗位画像的命中维度数（0=不匹配）。
  final int recommended;

  /// 薪资区间（K/月），双空表示面议。
  final int? salaryMin;
  final int? salaryMax;
  final int? salaryMonths;

  /// 服务端已格式化的薪资文案（匹配接口返回 salaryText，列表优先使用）。
  final String salaryTextRaw;

  /// 工作经验 / 最低学历 / 工作性质（字典中文标签）。
  final String workYears;
  final String education;
  final String jobType;

  /// 岗位职责 / 任职要求（换行分隔分点）。
  final String responsibility;
  final String requirement;

  /// 福利亮点（逗号分隔）。
  final String benefits;

  /// 企业备注（旧版岗位说明，仅作为兜底文案）。
  final String remark;

  /// 是否命中目标画像（用于「推荐」角标）。
  bool get isRecommended => recommended > 0;

  /// 薪资展示文案。
  String get salaryText {
    if (salaryTextRaw.isNotEmpty) return salaryTextRaw;
    if (salaryMin == null && salaryMax == null) return '薪资面议';
    final months = salaryMonths == null ? '' : ' · $salaryMonths薪';
    if (salaryMin != null && salaryMax != null) {
      return '$salaryMin-${salaryMax}K$months';
    }
    return salaryMin != null ? '${salaryMin}K 起' : '最高 ${salaryMax}K';
  }

  /// 卡片摘要：优先岗位职责，回退企业备注。
  String get summary {
    final lines = _splitLines(responsibility);
    if (lines.isNotEmpty) return lines.take(2).join('；');
    return remark;
  }

  /// 岗位职责条目。
  List<String> get responsibilityLines => _splitLines(responsibility);

  /// 任职要求条目。
  List<String> get requirementLines => _splitLines(requirement);

  /// 福利条目。
  List<String> get benefitList =>
      _splitLines(benefits, pattern: RegExp(r'[,，]'));

  static List<String> _splitLines(String text, {Pattern? pattern}) {
    if (text.isEmpty) return const [];
    return text
        .split(pattern ?? RegExp(r'[\n\r]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  factory JobSummary.fromJson(Map<String, dynamic> json) => JobSummary(
    id: _asInt(json['id']),
    tenantId: _asInt(json['tenantId']),
    jobName: _asString(json['jobName']),
    industry: _asString(json['industry']),
    tenantName: _asString(json['tenantName']),
    workLocation: _asString(json['workLocation']),
    recruitCount: json['recruitCount'] == null
        ? null
        : _asInt(json['recruitCount']),
    publishDate: _asString(json['publishDate']),
    status: _asString(json['status']),
    applied: json['applied'] == '1' || json['applied'] == 1,
    applyStatus: _asString(json['applyStatus']),
    recommended: json['recommended'] == null ? 0 : _asInt(json['recommended']),
    salaryMin: json['salaryMin'] == null ? null : _asInt(json['salaryMin']),
    salaryMax: json['salaryMax'] == null ? null : _asInt(json['salaryMax']),
    salaryMonths: json['salaryMonths'] == null
        ? null
        : _asInt(json['salaryMonths']),
    salaryTextRaw: _asString(json['salaryText']),
    workYears: _asString(json['workYears']),
    education: _asString(json['education']),
    jobType: _asString(json['jobType']),
    responsibility: _asString(json['responsibility']),
    requirement: _asString(json['requirement']),
    benefits: _asString(json['benefits']),
    remark: _asString(json['remark']),
  );

  /// 行业展示文案（本地映射，回退原码）。
  String get industryText => _industryLabel(industry);
}

/// 岗位匹配详情（`/interview/job/match` 的行内匹配字段）。
class JobMatchInfo {
  const JobMatchInfo({
    this.finalScore,
    this.confidence = 0,
    this.matchLevel = '',
    this.matchReasons = const [],
    this.missingSkills = const [],
    this.aiReason = '',
    this.aiEvidence = const [],
    this.aiRisk = '',
    this.aiDimensions = const {},
    this.aiConfidence,
  });

  /// 最终匹配分（0~100）；无可用维度时为 null。
  final double? finalScore;
  final double confidence;

  /// 匹配档位：高 / 中 / 低；为空表示未出分。
  final String matchLevel;

  /// 规则理由（最多 3 条）。
  final List<String> matchReasons;

  /// 能力缺口（最多 5 个）。
  final List<String> missingSkills;

  /// AI 匹配评语（已在服务端截断到 60 字）。
  final String aiReason;

  /// AI 评分证据（简历/JD 原句）。
  final List<String> aiEvidence;

  /// AI 风险提示。
  final String aiRisk;

  /// AI 分维度得分（skills/experience/education/location/potential）。
  final Map<String, num> aiDimensions;

  /// AI 自评置信度（0~1）。
  final double? aiConfidence;

  bool get hasLevel => matchLevel.isNotEmpty;

  /// 是否已有 AI 点评。
  bool get hasAi => aiReason.isNotEmpty;

  String get levelText => finalScore == null
      ? '匹配 · $matchLevel'
      : '匹配 · $matchLevel ${finalScore!.toStringAsFixed(0)}';

  factory JobMatchInfo.fromJson(Map<String, dynamic> json) => JobMatchInfo(
    finalScore: json['finalScore'] == null
        ? null
        : double.tryParse('${json['finalScore']}'),
    confidence: double.tryParse('${json['confidence']}') ?? 0,
    matchLevel: _asString(json['matchLevel']),
    matchReasons:
        (json['matchReasons'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const [],
    missingSkills:
        (json['missingSkills'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const [],
    aiReason: _asString(json['aiReason']),
    aiEvidence:
        (json['aiEvidence'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const [],
    aiRisk: _asString(json['aiRisk']),
    aiDimensions:
        (json['aiDimensions'] as Map?)?.map(
          (k, v) => MapEntry('$k', num.tryParse('$v') ?? 0),
        ) ??
        const {},
    aiConfidence: json['aiConfidence'] == null
        ? null
        : double.tryParse('${json['aiConfidence']}'),
  );
}

/// 我的投递（`/interview/job/applications` 的 `rows[]`）。
class JobApplication {
  const JobApplication({
    required this.id,
    this.jobId = 0,
    this.resumeId,
    this.status = '',
    this.applyTime,
    this.viewTime,
    this.withdrawTime,
    this.jobName = '',
    this.workLocation = '',
    this.tenantName = '',
    this.inviteId,
    this.inviteStatus = '',
  });

  final int id;
  final int jobId;
  final int? resumeId;

  /// 投递状态：submitted / viewed / withdrawn / …
  final String status;

  final DateTime? applyTime;
  final DateTime? viewTime;
  final DateTime? withdrawTime;
  final String jobName;
  final String workLocation;
  final String tenantName;

  /// 关联邀约 ID（为空表示企业尚未发出邀约）。
  final int? inviteId;
  final String inviteStatus;

  factory JobApplication.fromJson(Map<String, dynamic> json) => JobApplication(
    id: _asInt(json['id']),
    jobId: _asInt(json['jobId']),
    resumeId: json['resumeId'] == null ? null : _asInt(json['resumeId']),
    status: _asString(json['status']),
    applyTime: _asDateTime(json['applyTime']),
    viewTime: _asDateTime(json['viewTime']),
    withdrawTime: _asDateTime(json['withdrawTime']),
    jobName: _asString(json['jobName']),
    workLocation: _asString(json['workLocation']),
    tenantName: _asString(json['tenantName']),
    inviteId: json['inviteId'] == null ? null : _asInt(json['inviteId']),
    inviteStatus: _asString(json['inviteStatus']),
  );

  bool get canWithdraw => status == 'submitted' || status == 'viewed';

  String get statusText => _applicationStatusLabel(status);
}

/// 面试邀约（`/interview/invite/list` 的 `rows[]`）。
class InviteItem {
  const InviteItem({
    required this.id,
    this.jobId,
    this.jobNameSnapshot = '',
    this.inviteType = '',
    this.questionNames = '',
    this.meetingUrl = '',
    this.questionTypes = '',
    this.scheduledTime,
    this.expireTime,
    this.attemptNo,
    this.status = '',
    this.tenantName = '',
    this.sessionId,
    this.reportId,
  });

  final int id;
  final int? jobId;
  final String jobNameSnapshot;

  /// 邀约类型："0"=真人面试 / "1"=AI 面试。
  final String inviteType;
  final String questionNames;
  final String meetingUrl;
  final String questionTypes;
  final DateTime? scheduledTime;
  final DateTime? expireTime;
  final int? attemptNo;

  /// pending / accepted / rejected / expired / completed / cancelled
  final String status;
  final String tenantName;
  final int? sessionId;
  final int? reportId;

  factory InviteItem.fromJson(Map<String, dynamic> json) => InviteItem(
    id: _asInt(json['id']),
    jobId: json['jobId'] == null ? null : _asInt(json['jobId']),
    jobNameSnapshot: _asString(json['jobNameSnapshot']),
    inviteType: _asString(json['inviteType']),
    questionNames: _asString(json['questionNames']),
    meetingUrl: _asString(json['meetingUrl']),
    questionTypes: _asString(json['questionTypes']),
    scheduledTime: _asDateTime(json['scheduledTime']),
    expireTime: _asDateTime(json['expireTime']),
    attemptNo: json['attemptNo'] == null ? null : _asInt(json['attemptNo']),
    status: _asString(json['status']),
    tenantName: _asString(json['tenantName']),
    sessionId: json['sessionId'] == null ? null : _asInt(json['sessionId']),
    reportId: json['reportId'] == null ? null : _asInt(json['reportId']),
  );

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';

  String get typeText =>
      inviteType == '1' ? 'AI 面试' : (inviteType == '0' ? '真人面试' : '面试邀约');

  String get statusText => _inviteStatusLabel(status);
}

/// 简历摘要（`/interview/resume/list` 的 `rows[]`）。
class ResumeBrief {
  const ResumeBrief({
    required this.id,
    this.resumeName = '',
    this.isDefault = false,
    this.parseStatus = '',
  });

  final int id;
  final String resumeName;
  final bool isDefault;

  /// 解析状态（0=未解析 1=解析中 2=解析成功）。
  final String parseStatus;

  /// 是否已完成解析（只有解析成功的简历才能参与岗位匹配）。
  bool get isParsed => parseStatus == '2';

  factory ResumeBrief.fromJson(Map<String, dynamic> json) => ResumeBrief(
    id: _asInt(json['id']),
    resumeName: _asString(json['resumeName']),
    isDefault: json['isDefault'] == '1' || json['isDefault'] == 1,
    parseStatus: _asString(json['parseStatus']),
  );

  String get displayName => resumeName.isNotEmpty ? resumeName : '简历 #$id';
}

// ------------------------------------------------------------------ 字典映射

/// 岗位行业码映射（与后端 `industry_type` 字典一致）。
String _industryLabel(String raw) {
  switch (raw) {
    case '1':
      return '互联网';
    case '2':
      return '金融';
    case '3':
      return '制造业';
    case '4':
      return '教育培训';
    case '5':
      return '文化娱乐';
    case '6':
      return '人工智能';
    case '7':
      return '通用';
    case '8':
      return '企业服务';
    default:
      return raw;
  }
}

String _applicationStatusLabel(String raw) {
  switch (raw) {
    case 'submitted':
      return '已投递';
    case 'viewed':
      return '企业已查看';
    case 'withdrawn':
      return '已撤回';
    case 'invited':
      return '已邀约';
    case 'rejected':
      return '未通过';
    default:
      return raw.isEmpty ? '已投递' : raw;
  }
}

String _inviteStatusLabel(String raw) {
  switch (raw) {
    case 'pending':
      return '待处理';
    case 'accepted':
      return '已接受';
    case 'rejected':
      return '已拒绝';
    case 'expired':
      return '已过期';
    case 'completed':
      return '已完成';
    case 'cancelled':
      return '已取消';
    default:
      return raw.isEmpty ? '待处理' : raw;
  }
}

// ------------------------------------------------------------------ 解析工具

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}

String _asString(Object? value) => value?.toString() ?? '';

DateTime? _asDateTime(Object? value) {
  if (value == null) return null;
  final text = value.toString();
  return DateTime.tryParse(text) ??
      DateTime.tryParse(text.replaceFirst(' ', 'T'));
}
