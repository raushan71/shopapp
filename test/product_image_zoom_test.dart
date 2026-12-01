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
import 'package:itrsp_shop/views/eCommerce/products/components/product_image_zoom_dialog.dart';

void main() {
  testWidgets('photo and zoom button open the selected color image', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final details = _productDetails();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, _) => MaterialApp(
            localizationsDelegates: const [S.delegate],
            theme: getAppTheme(context: context, isDarkTheme: false),
            home: Scaffold(body: ProductImagePageView(productDetails: details)),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(ProductImagePageView));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProductImageZoomDialog), findsOneWidget);
    expect(_viewerImage(tester).imageUrl, 'https://example.com/default.jpg');

    await tester.tap(find.byType(CloseButton));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProductImageZoomDialog), findsNothing);

    container.read(selectedProductColorIndex.notifier).state = 1;
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byTooltip('Zoom image'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_viewerImage(tester).imageUrl, 'https://example.com/blue.jpg');
    expect(tester.takeException(), isNull);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProductImageZoomDialog), findsNothing);
    expect(container.read(selectedProductColorIndex), 1);
  });

  testWidgets('full-screen photo supports double-tap, pinch, and panning', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [S.delegate],
        home: ProductImageZoomDialog(imageUrl: '', productName: 'Product'),
      ),
    );
    await tester.pump();
    final viewer = find.byType(InteractiveViewer);
    final controller = tester
        .widget<InteractiveViewer>(viewer)
        .transformationController!;
    final center = tester.getCenter(viewer);

    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(center);
    await tester.pump();
    expect(controller.value.getMaxScaleOnAxis(), 3);

    final beforePan = controller.value.clone();
    await tester.drag(viewer, const Offset(40, 30));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.value, isNot(beforePan));

    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(center);
    await tester.pump();
    expect(controller.value, Matrix4.identity());

    final first = await tester.startGesture(
      center - const Offset(30, 0),
      pointer: 1,
    );
    final second = await tester.startGesture(
      center + const Offset(30, 0),
      pointer: 2,
    );
    await tester.pump();
    for (var distance = 40.0; distance <= 120; distance += 20) {
      await first.moveTo(center - Offset(distance, 0));
      await second.moveTo(center + Offset(distance, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await first.up();
    await second.up();
    await tester.pump();
    expect(controller.value.getMaxScaleOnAxis(), greaterThan(1));
    expect(controller.value.getMaxScaleOnAxis(), lessThanOrEqualTo(5));
    expect(tester.takeException(), isNull);
  });
}

CachedNetworkImage _viewerImage(WidgetTester tester) =>
    tester.widget<CachedNetworkImage>(
      find
          .descendant(
            of: find.byType(ProductImageZoomDialog),
            matching: find.byType(CachedNetworkImage),
          )
          .first,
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
    thumbnails: [
      product.Thumbnail(
        id: 1,
        thumbnail: '',
        url: 'https://example.com/default.jpg',
        type: 'image',
      ),
    ],
    colors: [
      product.Color(id: 1, name: 'Default', price: 0),
      product.Color(
        id: 2,
        name: 'Blue',
        price: 0,
        media: [
          product.Thumbnail(
            id: 2,
            thumbnail: '',
            url: 'https://example.com/blue.jpg',
            type: 'image',
          ),
        ],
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
