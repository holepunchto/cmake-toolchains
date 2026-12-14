#if defined(__ENVIRONMENT_OS_VERSION_MIN_REQUIRED__)
#define MINIMUM_VERSION __ENVIRONMENT_OS_VERSION_MIN_REQUIRED__
#elif defined(__ANDROID_MIN_SDK_VERSION__)
#define MINIMUM_VERSION __ANDROID_MIN_SDK_VERSION__
#endif

#if MINIMUM_VERSION != EXPECTED_MINIMUM_VERSION
#error "Built for the wrong minimum version"
#endif

int
check(void) {
  return MINIMUM_VERSION;
}
