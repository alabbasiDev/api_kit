import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';

import '../models/product.dart';

/// DummyJSON product list — offset body `{ products, total, skip, limit }`.
final class ProductDemoApi {
  ProductDemoApi(this._dio);

  final Dio _dio;
  static const int _pageSize = 10;

  /// GET /products?limit=10&skip=
  ///
  /// Page numbers are derived from `skip` and `limit`. Callers do not pass
  /// [Decoders.page]'s `currentPage`.
  Future<ApiResult<Page<Product>>> listProducts({required int page}) {
    final int skip = (page - 1) * _pageSize;
    return _dio
        .get<dynamic>(
          'products',
          queryParameters: <String, int>{'limit': _pageSize, 'skip': skip},
        )
        .decodeEnvelope(
          decode: Decoders.page(
            Product.fromJson,
            locator: const PageLocator(
              itemsPath: <String>['products'],
              perPagePath: <String>['limit'],
              totalPath: <String>['total'],
              offsetPath: <String>['skip'],
            ),
          ),
        );
  }
}
