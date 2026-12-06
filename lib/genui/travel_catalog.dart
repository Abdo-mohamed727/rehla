import 'package:genui/genui.dart';

import 'catalog/hotel_card_item.dart';
import 'catalog/trip_preview_card_item.dart';

final travelCatalog = BasicCatalogItems.asCatalog().copyWith(
  newItems: [hotelCardItem, tripPreviewCardItem],
);
