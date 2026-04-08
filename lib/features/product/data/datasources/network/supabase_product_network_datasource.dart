import 'package:google_play/core/data/network/base_supabase_datasourse.dart';
import 'package:google_play/core/data/network_schema_names_enum.dart';
import 'package:google_play/core/domain/result_pattern/result.dart';
import 'package:google_play/features/product/data/datasources/network/product_network_views_names_enum.dart';
import 'package:google_play/features/product/data/models/network/product_dto.dart';

class SupabaseProductNetworkDatasource
    extends BaseSupabaseDatasourse<ProductDto> {
  const SupabaseProductNetworkDatasource({required super.executor});

  @override
  ProductDto fromJson(Map<String, dynamic> json) => ProductDto.fromJson(json);

  Future<Result<List<ProductDto>>> getProducts({
    required NetworkProductViewsNames view,
    SchemaNamesEnum schemaName = SchemaNamesEnum.views,
    required ({String column, bool ascending}) order,
    required int page,
    int pageSize = 20,
  }) => getContent(
    view: view.name,
    schemaName: schemaName,
    order: order,
    page: page,
    pageSize: pageSize,
  );

  Future<Result<ProductDto?>> getProductById({
    required NetworkProductViewsNames view,
    required String id,
    SchemaNamesEnum schemaName = SchemaNamesEnum.views,
  }) => getContentById(view: view.name, id: id, schemaName: schemaName);
}
