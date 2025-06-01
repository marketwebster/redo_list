import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  InterstitialAd? _interstitialAd;
  DateTime? _lastInterstitialShown;
  static const String _lastInterstitialKey = 'last_interstitial_shown';
  static const String _appOpenCountKey = 'app_open_count';
  bool _isInitialized = false;
  bool _isInterstitialLoading = false;

  // Test ad unit IDs - these are Google's test ad unit IDs
  static const String _bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  
  // Getter for banner ad unit ID
  String get bannerAdUnitId => _bannerAdUnitId;

  // Initialize ads in the background
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      await MobileAds.instance.initialize();
      await _loadLastInterstitialShown();
      await _incrementAppOpenCount();
      _loadInterstitialAd().catchError((error) {
        print('Error loading interstitial ad during initialization: $error');
      });
      _isInitialized = true;
    } catch (e) {
      print('Error initializing ads: $e');
      // Continue without ads if initialization fails
    }
  }

  Future<void> _loadLastInterstitialShown() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_lastInterstitialKey);
    if (timestamp != null) {
      _lastInterstitialShown = DateTime.fromMillisecondsSinceEpoch(timestamp);
    }
  }

  Future<void> _saveLastInterstitialShown() async {
    final prefs = await SharedPreferences.getInstance();
    _lastInterstitialShown = DateTime.now();
    await prefs.setInt(_lastInterstitialKey, _lastInterstitialShown!.millisecondsSinceEpoch);
  }

  Future<int> _getAppOpenCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_appOpenCountKey) ?? 0;
  }

  Future<void> _incrementAppOpenCount() async {
    final prefs = await SharedPreferences.getInstance();
    final currentCount = await _getAppOpenCount();
    await prefs.setInt(_appOpenCountKey, currentCount + 1);
  }

  Future<void> _loadInterstitialAd() async {
    if (_isInterstitialLoading) return;
    
    _isInterstitialLoading = true;
    print('Loading interstitial ad...');
    
    try {
      await InterstitialAd.load(
        adUnitId: _interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            print('Interstitial ad loaded');
            _interstitialAd = ad;
            _isInterstitialLoading = false;
            
            // Set up full screen content callbacks
            _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                print('Ad dismissed');
                _interstitialAd?.dispose();
                _interstitialAd = null;
                // Pre-load the next ad
                _loadInterstitialAd().catchError((error) {
                  print('Error pre-loading next ad: $error');
                });
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                print('Failed to show ad: $error');
                ad.dispose();
                _interstitialAd = null;
                _loadInterstitialAd().catchError((error) {
                  print('Error loading next ad after failure: $error');
                });
              },
            );
          },
          onAdFailedToLoad: (error) {
            print('Interstitial ad failed to load: $error');
            _interstitialAd = null;
            _isInterstitialLoading = false;
            // Retry after a delay
            Future.delayed(const Duration(seconds: 30), () {
              _loadInterstitialAd().catchError((error) {
                print('Error in delayed retry of _loadInterstitialAd: $error');
              });
            });
          },
        ),
      );
    } catch (e) {
      print('Error loading interstitial ad: $e');
      _interstitialAd = null;
      _isInterstitialLoading = false;
      // Retry after a delay
      Future.delayed(const Duration(seconds: 30), () {
        _loadInterstitialAd().catchError((error) {
          print('Error in delayed retry of _loadInterstitialAd: $error');
        });
      });
    }
  }

  Future<void> showInterstitialAd() async {
    print('Attempting to show interstitial ad...');
    
    if (!_isInitialized) {
      print('AdService not initialized yet');
      await initialize();
    }

    final appOpenCount = await _getAppOpenCount();
    print('App open count: $appOpenCount');
    
    if (appOpenCount <= 3) {
      print('Skipping ad - first 3 opens');
      return; // Don't show ads for first three opens
    }

    final now = DateTime.now();
    if (_lastInterstitialShown != null) {
      final difference = now.difference(_lastInterstitialShown!);
      print('Last ad shown: ${_lastInterstitialShown}, ${difference.inHours} hours ago');
      
      if (difference.inHours < 24) {
        print('Skipping ad - shown in last 24 hours');
        return; // Only show once per day
      }
    }

    if (_interstitialAd == null) {
      print('No ad loaded, loading now...');
      await _loadInterstitialAd();
      return;
    }

    try {
      print('Showing interstitial ad...');
      _interstitialAd!.show();
      _lastInterstitialShown = now;
      await _saveLastInterstitialShown();
    } catch (e) {
      print('Error showing ad: $e');
    }
  }
  
  // Call this method when the app is opened
  void onAppOpened() {
    print('App opened, checking for interstitial ad...');
    // Show ad after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      showInterstitialAd().catchError((error) {
        print('Error showing interstitial ad: $error');
      });
    });
  }

  BannerAd? createBannerAd(BannerAdListener? listener) {
    if (!_isInitialized) {
      print('AdService not initialized when creating banner ad');
      return null;
    }
    
    try {
      print('Creating banner ad...');
      final bannerAd = BannerAd(
        adUnitId: _bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: listener ?? BannerAdListener(
          onAdLoaded: (ad) {
            print('Banner ad loaded');
          },
          onAdFailedToLoad: (ad, error) {
            print('Banner ad failed to load: $error');
            ad.dispose();
          },
          onAdOpened: (ad) => print('Banner ad opened'),
          onAdClosed: (ad) => print('Banner ad closed'),
        ),
      );
      
      bannerAd.load();
      return bannerAd;
    } catch (e) {
      print('Error creating banner ad: $e');
      return null;
    }
  }
}