import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models.dart';

class GeminiService {
  GeminiService({http.Client? client, String? apiKey})
    : _client = client ?? http.Client(),
      _apiKey = apiKey ?? const String.fromEnvironment('GEMINI_API_KEY');

  final http.Client _client;
  final String _apiKey;

  static const _ingredientsResponseSchema = <String, Object?>{
    'type': 'OBJECT',
    'properties': {
      'ingredients': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
    },
    'required': ['ingredients'],
  };

  static const _recipesResponseSchema = <String, Object?>{
    'type': 'OBJECT',
    'properties': {
      'recipes': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'name': {'type': 'STRING'},
            'ingredients': {
              'type': 'ARRAY',
              'items': {'type': 'STRING'},
            },
            'instructions': {
              'type': 'ARRAY',
              'items': {'type': 'STRING'},
            },
          },
          'required': ['name', 'ingredients', 'instructions'],
        },
      },
    },
    'required': ['recipes'],
  };

  Future<List<String>> recognizeIngredients(
    Uint8List imageBytes,
    String mimeType,
  ) async {
    final response = await _generate(
      contents: [
        {
          'parts': [
            {
              'text':
                  'Nhận diện các nguyên liệu thực phẩm nhìn thấy trong ảnh. '
                  'Chỉ trả về JSON đúng định dạng {"ingredients":["tên nguyên liệu"]}. '
                  'Không đoán những thứ không nhìn thấy rõ.',
            },
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Encode(imageBytes),
              },
            },
          ],
        },
      ],
      responseSchema: _ingredientsResponseSchema,
    );
    final items = _extractList(response, 'ingredients', 'nguyên liệu');
    final names = <String>[];
    for (final item in items) {
      if (item is! String) {
        throw const FormatException(
          'Tên nguyên liệu AI trả về không phải chuỗi văn bản.',
        );
      }
      final name = item.trim();
      if (name.isNotEmpty && !names.contains(name)) names.add(name);
    }
    return names;
  }

  Future<List<Recipe>> suggestRecipes(List<String> ingredients) async {
    final response = await _generate(
      contents: [
        {
          'parts': [
            {
              'text':
                  '''
Dựa trên các nguyên liệu người dùng đang có: ${ingredients.join(', ')}.
Đề xuất tối đa 5 món ăn đơn giản, ưu tiên dùng các nguyên liệu này và ghi rõ nguyên liệu còn thiếu (nếu có).
Chỉ trả về JSON đúng định dạng:
{"recipes":[{"name":"Tên món","ingredients":["nguyên liệu và định lượng"],"instructions":["bước nấu"]}]}
''',
            },
          ],
        },
      ],
      responseSchema: _recipesResponseSchema,
    );
    final items = _extractList(response, 'recipes', 'món ăn');
    return items.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'Mỗi món ăn AI trả về phải là một đối tượng JSON.',
        );
      }
      final name = item['name'];
      final recipeIngredients = item['ingredients'];
      final instructions = item['instructions'];
      if (name is! String ||
          recipeIngredients is! List ||
          instructions is! List ||
          name.trim().isEmpty) {
        throw const FormatException('Thông tin món ăn AI trả về không đầy đủ.');
      }
      return Recipe(
        name: name.trim(),
        ingredients: _asStringList(recipeIngredients, 'nguyên liệu'),
        instructions: _asStringList(instructions, 'cách chế biến'),
      );
    }).toList();
  }

  Future<Object?> _generate({
    required List<Map<String, Object?>> contents,
    required Map<String, Object?> responseSchema,
  }) async {
    if (_apiKey.isEmpty) {
      throw const GeminiException(
        'Chưa cấu hình Gemini API key. Hãy tạo gemini.env.json từ file mẫu và chạy lại ứng dụng với --dart-define-from-file=gemini.env.json.',
      );
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/gemini-3.5-flash-lite:generateContent',
      {'key': _apiKey},
    );
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': contents,
        'generationConfig': {
          'responseMimeType': 'application/json',
          'responseSchema': responseSchema,
        },
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var detail = 'Yêu cầu Gemini thất bại (${response.statusCode}).';
      try {
        final error = jsonDecode(response.body) as Map<String, dynamic>;
        final message = (error['error'] as Map<String, dynamic>?)?['message'];
        if (message is String && message.isNotEmpty) detail = message;
      } on FormatException {
        // Keep the useful HTTP status when the server does not return JSON.
      }
      throw GeminiException(detail);
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = body['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const GeminiException(
        'Gemini không trả về kết quả. Hãy thử lại với ảnh khác.',
      );
    }
    final firstCandidate = candidates.first;
    if (firstCandidate is! Map<String, dynamic>) {
      throw const GeminiException('Gemini trả về nội dung không hợp lệ.');
    }
    final content = firstCandidate['content'];
    if (content is! Map<String, dynamic>) {
      throw const GeminiException('Gemini không trả về nội dung văn bản.');
    }
    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) {
      throw const GeminiException('Gemini không trả về nội dung văn bản.');
    }
    final text = parts
        .whereType<Map<String, dynamic>>()
        .map((part) => part['text'])
        .whereType<String>()
        .join('\n')
        .trim();
    if (text.isEmpty) {
      throw const GeminiException('Gemini không trả về nội dung văn bản.');
    }
    return _decodeJson(text);
  }

  Object? _decodeJson(String text) {
    var normalized = text.trim();
    if (normalized.startsWith('```')) {
      normalized = normalized
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    Object? value;
    try {
      value = jsonDecode(normalized);
      if (value is String) value = jsonDecode(value);
    } on FormatException {
      throw const GeminiException(
        'Gemini trả về JSON không hợp lệ. Hãy thử lại.',
      );
    }

    if (value is! Map<String, dynamic> && value is! List) {
      throw const GeminiException(
        'Gemini trả về JSON nhưng không phải object hoặc danh sách. Hãy thử lại.',
      );
    }
    return value;
  }

  List<dynamic> _extractList(
    Object? response,
    String property,
    String description,
  ) {
    if (response is List) return response;
    if (response is Map<String, dynamic> && response[property] is List) {
      return response[property] as List<dynamic>;
    }
    throw FormatException(
      'AI không trả về danh sách $description theo cấu trúc mong đợi.',
    );
  }

  List<String> _asStringList(List<dynamic> values, String description) {
    if (values.any((value) => value is! String)) {
      throw FormatException(
        'Danh sách $description AI trả về chứa dữ liệu không phải văn bản.',
      );
    }
    return values.cast<String>().map((value) => value.trim()).toList();
  }
}

class GeminiException implements Exception {
  const GeminiException(this.message);

  final String message;

  @override
  String toString() => message;
}
