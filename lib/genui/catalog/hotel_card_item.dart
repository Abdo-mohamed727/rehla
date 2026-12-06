import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import 'hotel_card.dart';

final _hotelSchema = S.object(
  properties: {
    'name': S.string(description: 'The hotel name.'),
    'pricePerNight': S.number(
      description: 'Approximate price for one night, as a number only.',
    ),
    'currency': S.string(
      description: 'Currency code of the price, for example EGP or USD.',
    ),
    'rating': S.number(
      description: 'Guest rating from 0 to 5, for example 4.5.',
    ),
  },
  required: ['name', 'pricePerNight', 'currency', 'rating'],
);

final hotelCardItem = CatalogItem(
  name: 'HotelCard',
  dataSchema: _hotelSchema,
  widgetBuilder: (itemContext) {
    final json = itemContext.data as Map<String, Object?>;

    return HotelCard(
      name: json['name'] as String,
      pricePerNight: json['pricePerNight'] as num,
      currency: json['currency'] as String,
      rating: (json['rating'] as num).toDouble(),
    );
  },
);
