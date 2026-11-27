import '../../../core/network/api_client.dart';
import 'quiz_models.dart';

/// 刷题接口（`/interview/quiz/*`）。
///
/// 组卷请求只传题量与筛选条件；试卷生成后以 paperId 为载体继续作答与交卷。
class QuizApi {
  const QuizApi(this._client);

  final ApiClient _client;

  /// 随机组卷（默认单选 10 + 多选 5 + 判断 5；库存不足由服务端降级）。
  Future<QuizPaperData> createPaper({
    int singleCount = 10,
    int multiCount = 5,
    int judgeCount = 5,
    String? industry,
    int? skillFamilyId,
    String? difficulty,
  }) async {
    final res = await _client.postJson(
      '/interview/quiz/paper',
      data: {
        'singleCount': singleCount,
        'multiCount': multiCount,
        'judgeCount': judgeCount,
        if (industry != null && industry.trim().isNotEmpty) 'industry': industry,
        if (skillFamilyId != null && skillFamilyId > 0) 'skillFamilyId': skillFamilyId,
        if (difficulty != null && difficulty.trim().isNotEmpty) 'difficulty': difficulty,
      },
    );
    return QuizPaperData.fromJson(_dataMap(res));
  }

  /// 试卷详情：未交卷不含答案，已交卷含结果与解析。
  Future<QuizPaperData> paper(int paperId) async {
    final res = await _client.getJson('/interview/quiz/paper/$paperId');
    return QuizPaperData.fromJson(_dataMap(res));
  }

  /// 交卷判分（幂等）。
  Future<QuizPaperData> submitPaper(
    int paperId, {
    int? durationSec,
    required List<Map<String, dynamic>> answers,
  }) async {
    final res = await _client.postJson(
      '/interview/quiz/paper/$paperId/submit',
      data: {
        'durationSec': ?durationSec,
        'answers': answers,
      },
    );
    return QuizPaperData.fromJson(_dataMap(res));
  }

  /// 我的刷题记录（分页）。
  Future<(List<QuizRecordItem>, int)> records({
    int pageNum = 1,
    int pageSize = 10,
  }) async {
    final res = await _client.getJson(
      '/interview/quiz/records',
      query: {'pageNum': pageNum, 'pageSize': pageSize},
    );
    return (
      _rows(res).map(QuizRecordItem.fromJson).toList(),
      _total(res),
    );
  }

  Map<String, dynamic> _dataMap(Map<String, dynamic> res) {
    final data = res['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  List<Map<String, dynamic>> _rows(Map<String, dynamic> res) {
    final rows = res['rows'];
    if (rows is List) {
      return rows.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  int _total(Map<String, dynamic> res) {
    final total = res['total'];
    if (total is int) return total;
    if (total is num) return total.toInt();
    return int.tryParse('$total') ?? 0;
  }
}
