import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dynamic_wallpaper/providers/album_provider.dart';
import 'package:dynamic_wallpaper/services/storage_service.dart';
import 'package:dynamic_wallpaper/services/wallpaper_service.dart';
import 'package:dynamic_wallpaper/models/album.dart';
import 'package:dynamic_wallpaper/models/app_settings.dart';

class MockStorageService extends Mock implements StorageService {}

class MockWallpaperService extends Mock implements WallpaperService {}

class AlbumFake extends Fake implements Album {}

class AppSettingsFake extends Fake implements AppSettings {}

void main() {
  late AlbumProvider provider;
  late MockStorageService mockStorage;
  late MockWallpaperService mockWallpaper;

  setUpAll(() {
    registerFallbackValue(AlbumFake());
    registerFallbackValue(AppSettingsFake());
    registerFallbackValue(WallpaperTarget.both);
  });

  setUp(() {
    mockStorage = MockStorageService();
    mockWallpaper = MockWallpaperService();

    // Default mock behavior
    when(() => mockStorage.loadAlbums()).thenReturn([]);
    when(() => mockStorage.loadScheduleRules()).thenReturn([]);
    when(() => mockStorage.loadSettings()).thenReturn(AppSettings());
    when(() => mockStorage.saveAlbums(any())).thenAnswer((_) async {});
    when(() => mockStorage.saveSettings(any())).thenAnswer((_) async {});
    when(() => mockStorage.syncActiveAlbumToNative(any()))
        .thenAnswer((_) async {});
    when(() => mockWallpaper.cancelWork()).thenAnswer((_) async => true);
    when(() => mockWallpaper.scheduleWork(
          intervalSeconds: any(named: 'intervalSeconds'),
          enabled: any(named: 'enabled'),
        )).thenAnswer((_) async => true);

    provider = AlbumProvider(
      storageService: mockStorage,
      wallpaperService: mockWallpaper,
    );
  });

  group('AlbumProvider Tests', () {
    test('Initial state is empty', () {
      expect(provider.albums, isEmpty);
      expect(provider.activeAlbum, isNull);
    });

    test('addAlbum (createAlbum) adds it to the list and saves', () async {
      await provider.createAlbum('Nature');

      expect(provider.albums.length, 1);
      expect(provider.albums.first.name, 'Nature');
      verify(() => mockStorage.saveAlbums(any())).called(1);
    });

    test('Activate album updates state and syncs to native', () async {
      final albumId = (await provider.createAlbum('Cars')).id;

      await provider.activateAlbum(albumId);

      expect(provider.activeAlbum?.id, albumId);
      verify(() => mockStorage.syncActiveAlbumToNative(any())).called(1);
    });

    test('Deactivate album updates state and cancels work', () async {
      final albumId = (await provider.createAlbum('Cars')).id;
      await provider.activateAlbum(albumId);

      await provider.deactivateAlbum();

      expect(provider.activeAlbum, isNull);
      verify(() => mockWallpaper.cancelWork()).called(1);
    });

    test('Delete album removes it and deactivates if it was active', () async {
      final albumId = (await provider.createAlbum('Space')).id;
      await provider.activateAlbum(albumId);

      await provider.deleteAlbum(albumId);

      expect(provider.albums, isEmpty);
      expect(provider.activeAlbum, isNull);
      verify(() => mockWallpaper.cancelWork()).called(1);
    });
  });
}
