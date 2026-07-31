import 'package:animate_do/animate_do.dart';
import 'package:dots_indicator/dots_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/common%20repo/auth/onboard_notifier.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/widgets/oboard_button.dart';
import 'package:sadhana_cart/features/bottom%20nav/view/bottom_nav_bar_mobile.dart';
import 'package:sadhana_cart/features/onboard/model/onboard_model.dart';
import 'package:sadhana_cart/features/onboard/view%20model/onboard_view_model.dart';

class OnboardPageMobile extends ConsumerStatefulWidget {
  const OnboardPageMobile({super.key});

  @override
  ConsumerState<OnboardPageMobile> createState() => _OnboardPageMobileState();
}

class _OnboardPageMobileState extends ConsumerState<OnboardPageMobile> {
  late PageController _pageController;

  @override
  void initState() {
    _pageController = PageController();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final currentIndex = ref.watch(onboardDotController);
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        alignment: Alignment.center,
        children: [
          Container(color: theme.scaffoldBackgroundColor),
          Positioned(
            top: size.height * 0.50,
            child: Container(
              height: size.height * 0.50,
              width: size.width,
              decoration: const BoxDecoration(
                color: AppColor.primaryColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(40),
                  topRight: Radius.circular(40),
                ),
              ),
            ),
          ),
          PageView.builder(
            controller: _pageController,
            itemCount: onboardData.length,
            onPageChanged: (index) {
              ref.read(onboardDotController.notifier).state = index;
            },
            itemBuilder: (context, index) {
              final item = onboardData[index];
              return Padding(
                padding: const EdgeInsets.only(top: 60.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SlideInRight(
                      duration: const Duration(milliseconds: 500),
                      child: Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SlideInRight(
                      delay: const Duration(milliseconds: 300),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Text(
                          item.subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w400,
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    Flexible(
                      flex: 6,
                      child: SizedBox(
                        width: size.width * 0.92,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(32),
                              child: Image.asset(
                                item.imagePath,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    DotsIndicator(
                      dotsCount: onboardData.length,
                      position: currentIndex.toDouble(),
                      decorator: const DotsDecorator(
                        activeColor: Colors.white,
                        color: Colors.grey,
                      ),
                      onTap: (index) {
                        ref.read(onboardDotController.notifier).state = index;
                        _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    OboardButton(
                      text: currentIndex == onboardData.length - 1
                          ? "Start Shopping"
                          : "Next",
                      onPressed: () async {
                        final currentIndex = ref.read(onboardDotController);
                        if (currentIndex < onboardData.length - 1) {
                          ref.read(onboardDotController.notifier).state++;
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          if (context.mounted) {
                            ref.read(onboardProvider.notifier).setSeen();
                            navigateToReplacement(
                              context: context,
                              screen: const BottomNavBarMobile(),
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
