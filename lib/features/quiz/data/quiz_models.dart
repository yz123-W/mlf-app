/// 学生端刷题模型（`/interview/quiz/*`）。
///
/// 组卷时服务端把题干、选项、正确答案、解析写入试卷快照；
/// 交卷前不下发答案，交卷后返回逐题结果与解析。
library;

import '../../../shared/utils/json.dart';

/// 选项（key 为 A/B/C…，text 为选项内容）。
class QuizOption {
  const QuizOption({required this.key, required this.text});

  final String key;
  final String text;

  factory QuizOption.fromJson(Map<String, dynamic> json) => QuizOption(
        key: asString(json['key']),
        text: asString(json['text']),
      );
}

/// 试卷中的一道题。
class QuizQuestionItem {
  const QuizQuestionItem({
    required this.questionId,
    this.sortNo = 0,
    this.questionType = '',
    this.content = '',
    this.options = const [],
    this.correctKeys = const [],
    this.userKeys = const [],
    this.isCorrect = false,
    this.analysis = '',
  });

  final int questionId;
  final int sortNo;
  final String questionType;
  final String content;
  final List<QuizOption> options;

  /// 以下字段仅交卷后返回。
  final List<String> correctKeys;
  final List<String> userKeys;
  final bool isCorrect;
  final String analysis;

  bool get isMulti => questionType == '多选题';

  factory QuizQuestionItem.fromJson(Map<String, dynamic> json) => QuizQuestionItem(
        questionId: asInt(json['questionId']),
        sortNo: asInt(json['sortNo']),
        questionType: asString(json['questionType']),
        content: asString(json['content']),
        options: asMapList(json['options']).map(QuizOption.fromJson).toList(),
        correctKeys: _asStringList(json['correctKeys']),
        userKeys: _asStringList(json['userKeys']),
        isCorrect: json['isCorrect'] == true,
        analysis: asString(json['analysis']),
      );
}

/// 一次刷题试卷。
class QuizPaperData {
  const QuizPaperData({
    required this.paperId,
    this.status = '0',
    this.singleCount = 0,
    this.multiCount = 0,
    this.judgeCount = 0,
    this.total = 0,
    this.correctCount = 0,
    this.score = 0,
    this.durationSec,
    this.createTime,
    this.submitTime,
    this.items = const [],
  });

  final int paperId;

  /// 0=待交卷 1=已交卷
  final String status;
  final int singleCount;
  final int multiCount;
  final int judgeCount;
  final int total;
  final int correctCount;
  final double score;
  final int? durationSec;
  final String? createTime;
  final String? submitTime;
  final List<QuizQuestionItem> items;

  bool get submitted => status == '1';

  factory QuizPaperData.fromJson(Map<String, dynamic> json) => QuizPaperData(
        paperId: asInt(json['paperId']),
        status: asString(json['status'], fallback: '0'),
        singleCount: asInt(json['singleCount']),
        multiCount: asInt(json['multiCount']),
        judgeCount: asInt(json['judgeCount']),
        total: asInt(json['total']),
        correctCount: asInt(json['correctCount']),
        score: asDouble(json['score']),
        durationSec: json['durationSec'] == null ? null : asInt(json['durationSec']),
        createTime: asNullableString(json['createTime']),
        submitTime: asNullableString(json['submitTime']),
        items: asMapList(json['items']).map(QuizQuestionItem.fromJson).toList(),
      );
}

/// 刷题记录。
class QuizRecordItem {
  const QuizRecordItem({
    required this.id,
    this.status = '0',
    this.singleCount = 0,
    this.multiCount = 0,
    this.judgeCount = 0,
    this.totalCount = 0,
    this.correctCount = 0,
    this.score = 0,
    this.durationSec,
    this.createTime,
    this.submitTime,
  });

  final int id;
  final String status;
  final int singleCount;
  final int multiCount;
  final int judgeCount;
  final int totalCount;
  final int correctCount;
  final double score;
  final int? durationSec;
  final String? createTime;
  final String? submitTime;

  bool get submitted => status == '1';

  factory QuizRecordItem.fromJson(Map<String, dynamic> json) => QuizRecordItem(
        id: asInt(json['id']),
        status: asString(json['status'], fallback: '0'),
        singleCount: asInt(json['singleCount']),
        multiCount: asInt(json['multiCount']),
        judgeCount: asInt(json['judgeCount']),
        totalCount: asInt(json['totalCount']),
        correctCount: asInt(json['correctCount']),
        score: asDouble(json['score']),
        durationSec: json['durationSec'] == null ? null : asInt(json['durationSec']),
        createTime: asNullableString(json['createTime']),
        submitTime: asNullableString(json['submitTime']),
      );
}

List<String> _asStringList(Object? value) {
  if (value is List) {
    return value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }
  return const [];
}
