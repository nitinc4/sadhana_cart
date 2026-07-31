import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/banner/banner_notifier.dart';
import 'package:sadhana_cart/core/common%20repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/banner_loader.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';

class BannerListMobile extends ConsumerStatefulWidget {
  const BannerListMobile({super.key});

  @override
  ConsumerState<BannerListMobile> createState() => _BannerListMobileState();
}

class _BannerListMobileState extends ConsumerState<BannerListMobile> {
  final CarouselSliderController _carouselController = CarouselSliderController();
  int _currentIndex = 0;

  @override
  void initState() {
    Future.microtask(() {
      ref.read(bannerProvider.notifier).initBanners();
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bannerState = ref.watch(bannerProvider);

    if (bannerState.isLoading) {
      return const BannerLoader();
    }

    if (bannerState.banner?.length == 1) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: bannerState.banner![0].image,
          fit: BoxFit.cover,
          width: double.infinity,
          errorWidget: (context, error, stackTrace) {
            return Container(
              color: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.white10 
                  : Colors.grey[200],
              alignment: Alignment.center,
              child: const Icon(Icons.broken_image, size: 40),
            );
          },
        ),
      );
    }

    if (bannerState.banner?.isEmpty ?? true) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Theme.of(context).brightness == Brightness.dark 
              ? Colors.white10 
              : Colors.grey[300],
        ),
        child: Image.asset(
          AppImages.bannerImages.first.image,
          fit: BoxFit.cover,
          width: double.infinity,
        ),
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        CarouselSlider(
          carouselController: _carouselController,
          items: bannerState.banner!
              .map(
                (e) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 16.0),
                  child: GestureDetector(
                    onTap: () {
                      final productAsync = ref.read(
                        productByIdProvider(bannerState.banner!.first.productId),
                      );

                      productAsync.when(
                        data: (prod) {
                          navigateToProductDesignBasedOnCategory(
                            context: context,
                            categoryName: prod.category ?? '',
                            product: prod,
                          );
                        },
                        loading: () => const Loader(),
                        error: (error, stackTrace) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text('Failed to load user profile: $error'),
                          ),
                        ),
                      );
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      fit: StackFit.expand,
                      children: [
                        // The soft, expanded glow using the banner image
                        Positioned(
                          left: -30,
                          right: -30,
                          top: 0,
                          bottom: 0,
                          child: Opacity(
                            opacity: 0.7, 
                            child: ImageFiltered(
                              imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 30, tileMode: TileMode.decal),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: CachedNetworkImage(
                                  imageUrl: e.image,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // The actual banner image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: CachedNetworkImage(
                            imageUrl: e.image,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorWidget: (context, error, stackTrace) {
                              return Container(
                                color: Theme.of(context).brightness == Brightness.dark 
                                    ? Colors.white10 
                                    : Colors.grey[200],
                                alignment: Alignment.center,
                                child: const Icon(Icons.broken_image, size: 40),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
          options: CarouselOptions(
            height: size.height * 0.35,
            autoPlay: false,
            enlargeCenterPage: true,
            viewportFraction: 0.92,
            aspectRatio: 16 / 9,
            scrollDirection: Axis.horizontal,
            enableInfiniteScroll: true,
            scrollPhysics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none, // Prevent clipping the glow!
            onPageChanged: (index, reason) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
        ),
        Positioned(
          left: 12,
          child: CircleAvatar(
            backgroundColor: Colors.black45,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
              onPressed: () {
                _carouselController.previousPage(
                    duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
              },
            ),
          ),
        ),
        Positioned(
          right: 12,
          child: CircleAvatar(
            backgroundColor: Colors.black45,
            child: IconButton(
              icon: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
              onPressed: () {
                _carouselController.nextPage(
                    duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
              },
            ),
          ),
        ),
      ],
    );
  }
}
