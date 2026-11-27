import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import 'quiz_api.dart';

final quizApiProvider = Provider<QuizApi>(
  (ref) => QuizApi(ref.watch(apiClientProvider)),
);
