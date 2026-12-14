import 'package:dio/dio.dart';

/// A server error answer (`{ message }`, the shape the backend's exception filter sends) as a [DioException].
DioException httpError(String url, int status, String message) => DioException(
      requestOptions: RequestOptions(path: url),
      type: DioExceptionType.badResponse,
      response: Response(requestOptions: RequestOptions(path: url), statusCode: status, data: {'message': message}),
    );
