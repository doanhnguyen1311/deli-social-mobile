class APIResponse<T> {
  final T? data;
  final String message;
  final int statusCode;
  final bool success;

  APIResponse({
    this.data,
    required this.message,
    required this.statusCode,
    required this.success,
  });
}
