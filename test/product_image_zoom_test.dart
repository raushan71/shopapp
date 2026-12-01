import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itrsp_shop/config/theme.dart';
import 'package:itrsp_shop/controllers/misc/misc_controller.dart';
import 'package:itrsp_shop/generated/l10n.dart';
import 'package:itrsp_shop/models/eCommerce/product/product_details.dart'
    as product;
import 'package:itrsp_shop/views/eCommerce/products/components/product_image_page_view.dart';
import 'package:itrsp_shop/views/eCommerce/products/components/product_image_zoom.dart';

void main() {
  testWidgets('photo zooms inline without a zoom button or fullscreen route', (
    tester,
  ) async {
    await _pumpGallery(tester);
    expect(find.byIcon(Icons.zoom_in), findsNothing);
    expect(find.byType(IconButton), findsNothing);
    expect(_viewerImage(tester).imageUrl, 'https://example.com/default.jpg');

    await tester.tap(_photo());
    await tester.pump(const Duration(milliseconds: 400));
    expect(_imageTransform(tester), Matrix4.identity());
    expect(find.byType(Dialog), findsNothing);

    final bounds = tester.getRect(_photo());
    final tapPosition = bounds.topLeft + const Offset(80, 90);
    await _doubleTap(tester, tapPosition);
    final zoomed = _imageTransform(tester);
    expect(zoomed.getMaxScaleOnAxis(), 3);
    expect(zoomed.entry(0, 3), -160);
    expect(zoomed.entry(1, 3), -180);
    expect(tester.getRect(_photo()), bounds);
    expect(find.byType(Dialog), findsNothing);
    expect(Navigator.of(tester.element(_photo())).canPop(), isFalse);

    await _doubleTap(tester, tapPosition);
    expect(_imageTransform(tester), Matrix4.identity());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pinch and pan stay inside the photo without moving the gallery',
    (tester) async {
      final container = await _pumpGallery(tester);
      final center = tester.getCenter(_photo());
      await _pinch(tester, center, from: 20, to: 180);
      final zoomed = _imageTransform(tester).clone();
      expect(zoomed.getMaxScaleOnAxis(), 5);
      expect(container.read(currentPageController), 0);

      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.drag(_photo(), const Offset(-80, -60));
      await tester.pump(const Duration(milliseconds: 400));
      final panned = _imageTransform(tester);
      expect(panned, isNot(zoomed));
      expect(panned.getMaxScaleOnAxis(), 5);
      expect(container.read(currentPageController), 0);
      expect(scrollable.position.pixels, 0);

      final size = tester.getSize(_photo());
      expect(panned.entry(0, 3), inInclusiveRange(-size.width * 4, 0));
      expect(panned.entry(1, 3), inInclusiveRange(-size.height * 4, 0));

      await _pinch(tester, center, from: 100, to: 5);
      expect(_imageTransform(tester), Matrix4.identity());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('unzoomed photos allow gallery swipes and page scrolling', (
    tester,
  ) async {
    final container = await _pumpGallery(tester);
    await tester.drag(_photo(), const Offset(-300, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(container.read(currentPageController), 1);
    expect(_viewerImage(tester).imageUrl, 'https://example.com/back.jpg');

    await tester.drag(_photo(), const Offset(0, -150));
    await tester.pump(const Duration(milliseconds: 400));
    final scrollable = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(scrollable.position.pixels, greaterThan(0));
    expect(container.read(currentPageController), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing color resets zoom and uses the selected color photos', (
    tester,
  ) async {
    final container = await _pumpGallery(tester);
    await _doubleTap(tester, tester.getCenter(_photo()));
    expect(_imageTransform(tester).getMaxScaleOnAxis(), 3);

    container.read(selectedProductColorIndex.notifier).state = 1;
    await tester.pump();
    await tester.pump();
    expect(_viewerImage(tester).imageUrl, 'https://example.com/blue.jpg');
    expect(_imageTransform(tester), Matrix4.identity());
    expect(container.read(currentPageController), 0);

    await tester.drag(_photo(), const Offset(-300, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(_viewerImage(tester).imageUrl, 'https://example.com/blue-back.jpg');
    expect(container.read(currentPageController), 1);

    container.read(selectedProductColorIndex.notifier).state = 0;
    await tester.pump();
    await tester.pump();
    expect(_viewerImage(tester).imageUrl, 'https://example.com/default.jpg');
    expect(_imageTransform(tester), Matrix4.identity());
    expect(container.read(currentPageController), 0);
    expect(tester.takeException(), isNull);
  });
}

Future<ProviderContainer> _pumpGallery(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, _) => MaterialApp(
          localizationsDelegates: const [S.delegate],
          theme: getAppTheme(context: context, isDarkTheme: false),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  ProductImagePageView(productDetails: _productDetails()),
                  const SizedBox(height: 1200),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return container;
}

Finder _photo() => find.byType(ProductImageZoom).hitTestable();

Matrix4 _imageTransform(WidgetTester tester) => tester
    .widget<Transform>(
      find.descendant(of: _photo(), matching: find.byType(Transform)).first,
    )
    .transform;

CachedNetworkImage _viewerImage(WidgetTester tester) {
  return tester.widget<CachedNetworkImage>(
    find
        .descendant(of: _photo(), matching: find.byType(CachedNetworkImage))
        .first,
  );
}

Future<void> _doubleTap(WidgetTester tester, Offset position) async {
  await tester.tapAt(position);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tapAt(position);
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _pinch(
  WidgetTester tester,
  Offset center, {
  required double from,
  required double to,
}) async {
  final first = await tester.startGesture(center - Offset(from, 0), pointer: 1);
  final second = await tester.startGesture(
    center + Offset(from, 0),
    pointer: 2,
  );
  await tester.pump();
  for (var step = 1; step <= 10; step++) {
    final distance = from + (to - from) * step / 10;
    await first.moveTo(center - Offset(distance, 0));
    await second.moveTo(center + Offset(distance, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await first.up();
  await second.up();
  await tester.pump(const Duration(milliseconds: 400));
}

product.Thumbnail _media(int id, String name) => product.Thumbnail(
  id: id,
  thumbnail: 'https://example.com/$name-thumb.jpg',
  url: 'https://example.com/$name.jpg',
  type: 'image',
);

product.ProductDetails _productDetails() => product.ProductDetails(
  product: product.Product(
    id: 1,
    name: 'Product',
    shortDescription: '',
    price: 100,
    discountPrice: 0,
    discountPercentage: 0,
    rating: 0,
    totalReviews: '0',
    totalSold: '0',
    quantity: 1,
    isFavorite: false,
    thumbnails: [_media(1, 'default'), _media(2, 'back')],
    colors: [
      product.Color(id: 1, name: 'Default', price: 0),
      product.Color(
        id: 2,
        name: 'Blue',
        price: 0,
        media: [_media(3, 'blue'), _media(4, 'blue-back')],
      ),
    ],
    productSizeList: [],
    brand: null,
    colorVariationName: null,
    orderOptions: product.OrderOptions.fromMap({}),
    shop: product.ShopInfo(
      id: 1,
      name: 'Shop',
      logo: '',
      estimatedDeliveryTime: '',
      deliveryCharge: 0,
    ),
    description: '',
  ),
  relatedProducts: [],
);
