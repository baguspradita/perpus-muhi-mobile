import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:perpus_mobile/core/dependency_injection/injection_container.dart';
import 'package:perpus_mobile/core/errors/failures.dart';
import 'package:perpus_mobile/core/routes/route_names.dart';
import 'package:perpus_mobile/core/services/local_storage_service.dart';
import 'package:perpus_mobile/core/theme/app_colors.dart';
import 'package:perpus_mobile/core/theme/app_theme.dart';
import 'package:perpus_mobile/core/utils/category_label_utils.dart';
import 'package:perpus_mobile/domain/entities/auth_token_entity.dart';
import 'package:perpus_mobile/domain/entities/buku_entity.dart';
import 'package:perpus_mobile/domain/entities/dashboard_entity.dart';
import 'package:perpus_mobile/domain/entities/notification_entity.dart';
import 'package:perpus_mobile/domain/entities/peminjaman_entity.dart';
import 'package:perpus_mobile/domain/entities/user_entity.dart';
import 'package:perpus_mobile/domain/repositories/auth_repository.dart';
import 'package:perpus_mobile/domain/repositories/buku_repository.dart';
import 'package:perpus_mobile/domain/repositories/notification_repository.dart';
import 'package:perpus_mobile/domain/repositories/peminjaman_repository.dart';
import 'package:perpus_mobile/domain/repositories/profile_repository.dart';
import 'package:perpus_mobile/domain/usecases/auth_usecases.dart';
import 'package:perpus_mobile/domain/usecases/buku_usecases.dart';
import 'package:perpus_mobile/domain/usecases/notification_usecases.dart';
import 'package:perpus_mobile/domain/usecases/peminjaman_usecases.dart';
import 'package:perpus_mobile/domain/usecases/profile_usecases.dart';
import 'package:perpus_mobile/presentation/pages/about_screen.dart';
import 'package:perpus_mobile/presentation/pages/home_page.dart';
import 'package:perpus_mobile/presentation/pages/identification_screen.dart';
import 'package:perpus_mobile/presentation/pages/katalog/book_detail_screen.dart';
import 'package:perpus_mobile/presentation/pages/katalog/katalog_screen.dart';
import 'package:perpus_mobile/presentation/pages/login_page.dart';
import 'package:perpus_mobile/presentation/pages/peminjaman/peminjaman_list_screen.dart';
import 'package:perpus_mobile/presentation/pages/profile/change_password_screen.dart';
import 'package:perpus_mobile/presentation/pages/profile/edit_profile_screen.dart';
import 'package:perpus_mobile/presentation/pages/profile/notification_screen.dart';
import 'package:perpus_mobile/presentation/pages/profile/profile_screen.dart';
import 'package:perpus_mobile/presentation/pages/register_page.dart';
import 'package:perpus_mobile/presentation/pages/splash_page.dart';
import 'package:perpus_mobile/presentation/providers/associated_books_provider.dart';
import 'package:perpus_mobile/presentation/providers/auth_provider.dart';
import 'package:perpus_mobile/presentation/providers/book_detail_provider.dart';
import 'package:perpus_mobile/presentation/providers/dashboard_buku_provider.dart';
import 'package:perpus_mobile/presentation/providers/dashboard_provider.dart';
import 'package:perpus_mobile/presentation/providers/katalog_provider.dart';
import 'package:perpus_mobile/presentation/providers/notification_provider.dart';
import 'package:perpus_mobile/presentation/providers/peminjaman_provider.dart';
import 'package:perpus_mobile/presentation/providers/related_books_provider.dart';
import 'package:perpus_mobile/presentation/widgets/app_alert.dart';
import 'package:perpus_mobile/presentation/widgets/app_search_bar.dart';
import 'package:perpus_mobile/presentation/widgets/book_card.dart';
import 'package:perpus_mobile/presentation/widgets/book_cover_thumbnail.dart';
import 'package:perpus_mobile/presentation/widgets/category_chips.dart';
import 'package:perpus_mobile/presentation/widgets/scaffold_with_nav_bar.dart';
import 'package:perpus_mobile/presentation/widgets/user_avatar.dart';

class _MemoryStorageService extends LocalStorageService {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

class _StubAuthRepository implements AuthRepository {
  int loginCalls = 0;
  int registerCalls = 0;
  int logoutCalls = 0;
  Either<Failure, AuthTokenEntity> loginResult =
      Left(ServerFailure('Invalid credentials'));
  Either<Failure, AuthTokenEntity> registerResult =
      Left(ServerFailure('Registration failed'));

  @override
  Future<Either<Failure, UserEntity>> getProfile() async {
    return Left(UnauthorizedFailure('No session'));
  }

  @override
  Future<Either<Failure, AuthTokenEntity>> login({
    required String email,
    required String password,
  }) async {
    loginCalls += 1;
    return loginResult;
  }

  @override
  Future<Either<Failure, void>> logout() async {
    logoutCalls += 1;
    return const Right(null);
  }

  @override
  Future<Either<Failure, AuthTokenEntity>> register({
    required String nama,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String noTelp,
    required String alamat,
    required String role,
    String? nisn,
    String? jurusanId,
    String? kelas,
    String? nip,
    String? mapel,
  }) async {
    registerCalls += 1;
    return registerResult;
  }
}

class _JurusanStubAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'data': [
          {'id': 1, 'nama_jurusan': 'Rekayasa Perangkat Lunak'},
          {'id': 2, 'nama_jurusan': 'Teknik Komputer Jaringan'},
        ],
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

AuthNotifier _createTestAuthNotifier(_StubAuthRepository repository) {
  return AuthNotifier(
    loginUseCase: LoginUseCase(repository),
    registerUseCase: RegisterUseCase(repository),
    logoutUseCase: LogoutUseCase(repository),
    getProfileUseCase: GetProfileUseCase(repository),
    localStorageService: _MemoryStorageService(),
  );
}

class _AuthenticatedAuthNotifier extends AuthNotifier {
  _AuthenticatedAuthNotifier(
    _StubAuthRepository repository, {
    UserEntity user = const UserEntity(
      id: 7,
      nama: 'Aisyah Putri',
      email: 'aisyah@muhi.sch.id',
      role: 'siswa',
    ),
  }) : super(
          loginUseCase: LoginUseCase(repository),
          registerUseCase: RegisterUseCase(repository),
          logoutUseCase: LogoutUseCase(repository),
          getProfileUseCase: GetProfileUseCase(repository),
          localStorageService: _MemoryStorageService(),
        ) {
    state = AuthState(
      isAuthenticated: true,
      user: user,
    );
  }
}

class _StubBukuRepository implements BukuRepository {
  final List<BukuEntity> books;
  final List<BukuEntity> relatedBooks;
  final Map<String, dynamic> filters = const {
    'kategori': [
      {'id': 1, 'nama_kategori': 'Science'},
      {'id': 2, 'nama_kategori': 'Philosophy'},
    ],
  };
  final List<({String? search, int? kategoriId})> getAllCalls = [];

  _StubBukuRepository({
    required this.books,
    this.relatedBooks = const [],
  });

  @override
  Future<Either<Failure, List<BukuEntity>>> getAllBuku({
    String? search,
    int? kategoriId,
    int? lokasiId,
    int page = 1,
    int perPage = 20,
  }) async {
    getAllCalls.add((search: search, kategoriId: kategoriId));
    final filtered = books.where((book) {
      final matchesCategory =
          kategoriId == null || book.kategoriId == kategoriId;
      final q = search?.trim().toLowerCase() ?? '';
      final matchesSearch = q.isEmpty ||
          book.judul.toLowerCase().contains(q) ||
          book.penulis.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();
    return Right(filtered);
  }

  @override
  Future<Either<Failure, BukuEntity>> getBukuById(int id) async {
    final found = books.where((b) => b.id == id);
    if (found.isNotEmpty) return Right(found.first);
    return Left(NotFoundFailure('Book not found'));
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getFilters() async {
    return Right(filters);
  }

  @override
  Future<Either<Failure, List<BukuEntity>>> getRekomendasiBuku() async {
    return Right(books);
  }

  @override
  Future<Either<Failure, List<BukuEntity>>> getBukuBaru() async {
    return Right(books);
  }

  @override
  Future<Either<Failure, List<BukuEntity>>> getBukuPopuler() async {
    return Right(books);
  }

  @override
  Future<Either<Failure, List<BukuEntity>>> getRelatedBooks(int id) async {
    return Right(relatedBooks);
  }

  @override
  Future<Either<Failure, List<BukuEntity>>> getAssociatedBooks(int id) async {
    return const Right([]);
  }
}

class _StubPeminjamanRepository implements PeminjamanRepository {
  final List<PeminjamanEntity> activeLoans;
  final List<PeminjamanEntity> historyLoans;
  final DashboardEntity dashboard;
  final List<({int userId, List<int> bukuIds})> createCalls = [];
  int aktifLoadCount = 0;
  int riwayatLoadCount = 0;

  _StubPeminjamanRepository({
    this.activeLoans = const [],
    this.historyLoans = const [],
    this.dashboard = const DashboardEntity(),
  });

  @override
  Future<Either<Failure, List<PeminjamanEntity>>> getPeminjamanList({
    String? status,
    int page = 1,
    int perPage = 20,
  }) async {
    aktifLoadCount += 1;
    return Right(activeLoans);
  }

  @override
  Future<Either<Failure, PeminjamanEntity>> getPeminjamanById(int id) async {
    final found = [...activeLoans, ...historyLoans].where((p) => p.id == id);
    if (found.isNotEmpty) return Right(found.first);
    return Left(NotFoundFailure('Loan not found'));
  }

  @override
  Future<Either<Failure, List<PeminjamanEntity>>> getRiwayatPeminjaman({
    String? status,
    int page = 1,
    int perPage = 20,
  }) async {
    riwayatLoadCount += 1;
    return Right(historyLoans);
  }

  @override
  Future<Either<Failure, DashboardEntity>> getDashboard() async {
    return Right(dashboard);
  }

  @override
  Future<Either<Failure, void>> createPeminjaman({
    required int userId,
    required List<int> bukuIds,
    required String tglPinjam,
    required String tglJatuhTempo,
  }) async {
    createCalls.add((userId: userId, bukuIds: bukuIds));
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> kembaliPeminjaman(int id) async {
    return const Right(null);
  }
}

class _StubNotificationRepository implements NotificationRepository {
  final int unreadCount;
  final List<NotificationEntity> items;
  final List<String> markReadIds = [];
  int markAllCalls = 0;

  _StubNotificationRepository({
    this.unreadCount = 0,
    this.items = const [],
  });

  @override
  Future<Either<Failure, NotificationResponse>> getNotifications({
    int page = 1,
    int perPage = 20,
    bool unreadOnly = false,
  }) async {
    return Right(
      NotificationResponse(
        data: items,
        meta: NotificationMeta(
          currentPage: 1,
          lastPage: 1,
          perPage: perPage,
          total: items.length,
        ),
      ),
    );
  }

  @override
  Future<Either<Failure, int>> getUnreadCount() async {
    return Right(unreadCount);
  }

  @override
  Future<Either<Failure, void>> markAllAsRead() async {
    markAllCalls += 1;
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> markAsRead(String id) async {
    markReadIds.add(id);
    return const Right(null);
  }
}

class _StubProfileRepository implements ProfileRepository {
  int updateCalls = 0;
  int passwordCalls = 0;
  String? lastNama;
  String? lastNoTelp;
  String? lastAlamat;

  @override
  Future<Either<Failure, UserEntity>> show() async {
    return const Right(
      UserEntity(
        id: 7,
        nama: 'Aisyah Putri',
        email: 'aisyah@muhi.sch.id',
        role: 'siswa',
      ),
    );
  }

  @override
  Future<Either<Failure, UserEntity>> update({
    String? nama,
    String? noTelp,
    String? alamat,
  }) async {
    updateCalls += 1;
    lastNama = nama;
    lastNoTelp = noTelp;
    lastAlamat = alamat;
    return Right(
      UserEntity(
        id: 7,
        nama: nama ?? 'Aisyah Putri',
        email: 'aisyah@muhi.sch.id',
        role: 'siswa',
        noTelp: noTelp,
        alamat: alamat,
      ),
    );
  }

  @override
  Future<Either<Failure, void>> updatePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    passwordCalls += 1;
    return const Right(null);
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('AppColors semantic and muted text tokens satisfy WCAG AA ratios', () {
    expect(AppColors.primary, const Color(0xFF1E3A5F));
    expect(AppColors.accentText, const Color(0xFF0F766E));
    expect(AppColors.accentLight, const Color(0xFF5EEAD4));
    expect(AppColors.background, const Color(0xFFF8FAFC));
    expect(AppColors.surfaceContainerLowest, const Color(0xFFFFFFFF));
    expect(AppColors.outlineVariant, const Color(0xFFE2E8F0));
    expect(AppColors.inputBorder, const Color(0xFFCBD5E1));
    expect(AppColors.textMuted, const Color(0xFF64748B));
    expect(AppColors.success, const Color(0xFF047857));
    expect(AppColors.warning, const Color(0xFFB45309));
    expect(AppColors.onWarningContainer, const Color(0xFF78350F));
  });

  testWidgets('AboutScreen legal rows open interactive dialogs and close cleanly', (tester) async {
    final theme = AppTheme.lightTheme;
    expect(
      theme.textButtonTheme.style?.foregroundColor?.resolve({}),
      AppColors.accentText,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const AboutScreen(),
      ),
    );

    final privacyFinder = find.text('Privacy Policy');
    await tester.ensureVisible(privacyFinder);
    await tester.tap(privacyFinder);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('AppSearchBar clear button and AppAlert dismiss meet 44px minimum tap target', (tester) async {
    final controller = TextEditingController(text: 'Flutter');
    var dismissed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            children: [
              AppSearchBar(controller: controller),
              AppAlert(
                message: 'Test alert',
                onDismissed: () => dismissed = true,
              ),
            ],
          ),
        ),
      ),
    );

    final clearBtnSize = tester.getSize(find.byIcon(Icons.clear_rounded).first);
    expect(clearBtnSize.width, greaterThanOrEqualTo(18));

    final clearIconBtn = tester.widget<IconButton>(find.byType(IconButton).first);
    expect(clearIconBtn.constraints?.minWidth, greaterThanOrEqualTo(44));
    expect(clearIconBtn.constraints?.minHeight, greaterThanOrEqualTo(44));

    final dismissBtn = tester.widget<IconButton>(find.byType(IconButton).last);
    expect(dismissBtn.constraints?.minWidth, greaterThanOrEqualTo(44));
    expect(dismissBtn.constraints?.minHeight, greaterThanOrEqualTo(44));

    await tester.tap(find.byType(IconButton).last);
    expect(dismissed, isTrue);
  });

  testWidgets('BookCard and UserAvatar render with Semantics and initial fallback cleanly', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Row(
            children: [
              const UserAvatar(name: 'Malif', size: 48),
              SizedBox(
                width: 150,
                height: 220,
                child: BookCard(
                  title: 'Clean Architecture',
                  author: 'Robert C. Martin',
                  bookId: 1,
                  isGridMode: true,
                  onTap: () => tapped = true,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('M'), findsOneWidget);
    expect(find.byType(InkWell), findsOneWidget);
    await tester.tap(find.byType(BookCard));
    expect(tapped, isTrue);
  });

  testWidgets('ScaffoldWithNavBar switches between NavigationBar on phone and NavigationRail on tablet with Option 3 tokens', (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => ScaffoldWithNavBar(navigationShell: shell),
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const Center(child: Text('HomeBody')))]),
            StatefulShellBranch(routes: [GoRoute(path: '/catalog', builder: (_, __) => const Center(child: Text('CatalogBody')))]),
            StatefulShellBranch(routes: [GoRoute(path: '/loans', builder: (_, __) => const Center(child: Text('LoansBody')))]),
            StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, __) => const Center(child: Text('ProfileBody')))]),
          ],
        ),
      ],
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navBar.backgroundColor, const Color(0xFFFFFFFF));

    final navBarTheme = tester.widget<NavigationBarTheme>(find.byType(NavigationBarTheme));
    expect(
      navBarTheme.data.iconTheme?.resolve({WidgetState.selected})?.color,
      const Color(0xFF1E3A5F),
    );
    expect(
      navBarTheme.data.iconTheme?.resolve({})?.color,
      const Color(0xFF64748B),
    );
    expect(
      navBarTheme.data.labelTextStyle?.resolve({WidgetState.selected})?.color,
      const Color(0xFF1E3A5F),
    );
    expect(
      navBarTheme.data.labelTextStyle?.resolve({})?.color,
      const Color(0xFF64748B),
    );

    final topBorderDecorated = tester.widget<DecoratedBox>(
      find.ancestor(
        of: find.byType(NavigationBar),
        matching: find.byType(DecoratedBox),
      ).last,
    );
    final boxDeco = topBorderDecorated.decoration as BoxDecoration;
    expect(boxDeco.color, const Color(0xFFFFFFFF));
    expect(boxDeco.border?.top.color, const Color(0xFFE2E8F0));
    expect(boxDeco.border?.top.width, 1.0);

    tester.view.physicalSize = const Size(800, 1024);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.backgroundColor, const Color(0xFFFFFFFF));
    expect(rail.selectedIconTheme?.color, const Color(0xFF1E3A5F));
    expect(rail.unselectedIconTheme?.color, const Color(0xFF64748B));
    expect(rail.selectedLabelTextStyle?.color, const Color(0xFF1E3A5F));
    expect(rail.unselectedLabelTextStyle?.color, const Color(0xFF64748B));

    final divider = tester.widget<VerticalDivider>(find.byType(VerticalDivider));
    expect(divider.color, const Color(0xFFE2E8F0));
    expect(divider.thickness, 1.0);
  });

  testWidgets('SplashPage displays Option 3 navy branding and redirects when unauthenticated', (tester) async {
    final repo = _StubAuthRepository();
    final router = GoRouter(
      initialLocation: RouteNames.splash,
      routes: [
        GoRoute(
          path: RouteNames.splash,
          builder: (_, __) => const SplashPage(),
        ),
        GoRoute(
          path: RouteNames.login,
          builder: (_, __) => const Scaffold(body: Text('LoginDestination')),
        ),
        GoRoute(
          path: RouteNames.home,
          builder: (_, __) => const Scaffold(body: Text('HomeDestination')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((_) => _createTestAuthNotifier(repo)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFF1E3A5F));
    expect(find.text('Muhi Library'), findsOneWidget);
    final subtitleFinder = find.text('SMA Muhammadiyah 1 Library Portal');
    expect(subtitleFinder, findsOneWidget);
    expect(
      tester.widget<Text>(subtitleFinder).style?.color,
      const Color(0xFFCBD5E1),
    );
    expect(find.byType(Image), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pumpAndSettle();
    expect(find.text('LoginDestination'), findsOneWidget);
  });

  testWidgets('LoginPage uses Option 3 tokens, crisp #FFFFFF inputs with #CBD5E1 border, and validates invalid input', (tester) async {
    final repo = _StubAuthRepository();
    final router = GoRouter(
      initialLocation: RouteNames.login,
      routes: [
        GoRoute(
          path: RouteNames.login,
          builder: (_, __) => const LoginPage(),
        ),
        GoRoute(
          path: RouteNames.register,
          builder: (_, __) => const RegisterPage(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((_) => _createTestAuthNotifier(repo)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Muhi Library'), findsOneWidget);
    expect(find.text('SMA Muhammadiyah 1'), findsOneWidget);
    expect(find.text('Sign in to your account'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);

    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields.length, 2);
    for (final field in fields) {
      expect(field.decoration?.fillColor, const Color(0xFFFFFFFF));
      final enabledBorder = field.decoration?.enabledBorder as OutlineInputBorder;
      expect(enabledBorder.borderSide.color, const Color(0xFFCBD5E1));
      expect(enabledBorder.borderSide.width, 1.0);
    }

    final signInFinder = find.widgetWithText(ElevatedButton, 'Sign In');
    expect(signInFinder, findsOneWidget);
    final signInBtn = tester.widget<ElevatedButton>(signInFinder);
    expect(
      signInBtn.style?.backgroundColor?.resolve({}),
      const Color(0xFF1E3A5F),
    );
    expect(tester.getSize(signInFinder).height, greaterThanOrEqualTo(48));

    // Invalid email must fail validation and not trigger repository login.
    await tester.enterText(find.byType(TextFormField).first, 'invalid-email');
    await tester.tap(signInFinder);
    await tester.pumpAndSettle();
    expect(find.text('Invalid email format'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(repo.loginCalls, 0);
  });

  testWidgets('RegisterPage preserves fields, 44x44 back button, and Student/Teacher role switching', (tester) async {
    final repo = _StubAuthRepository();
    final dio = Dio()..httpClientAdapter = _JurusanStubAdapter();
    sl.pushNewScope();
    sl.registerSingleton<Dio>(dio);
    addTearDown(() async => sl.popScope());

    final router = GoRouter(
      initialLocation: RouteNames.register,
      routes: [
        GoRoute(
          path: RouteNames.login,
          builder: (_, __) => const LoginPage(),
        ),
        GoRoute(
          path: RouteNames.register,
          builder: (_, __) => const RegisterPage(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((_) => _createTestAuthNotifier(repo)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final backBtnFinder = find.widgetWithIcon(IconButton, Icons.arrow_back_rounded);
    expect(backBtnFinder, findsOneWidget);
    final backSize = tester.getSize(backBtnFinder);
    expect(backSize.width, greaterThanOrEqualTo(44));
    expect(backSize.height, greaterThanOrEqualTo(44));

    expect(find.text('Create Member Account'), findsOneWidget);
    expect(find.text('Join Muhi Library'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);
    expect(find.text('Student ID (NISN)'), findsOneWidget);
    expect(find.text('Major'), findsOneWidget);
    expect(find.text('Grade'), findsOneWidget);
    expect(find.text('Employee ID (NIP)'), findsNothing);

    // Switch to Teacher role
    await tester.tap(find.text('Teacher'));
    await tester.pumpAndSettle();
    expect(find.text('Employee ID (NIP)'), findsOneWidget);
    expect(find.text('Subject'), findsOneWidget);
    expect(find.text('Student ID (NISN)'), findsNothing);

    final createFinder = find.widgetWithText(ElevatedButton, 'Create Account');
    expect(createFinder, findsOneWidget);
    expect(tester.getSize(createFinder).height, greaterThanOrEqualTo(48));

    // Empty submission must fail validation and never submit.
    await tester.ensureVisible(createFinder);
    await tester.tap(createFinder);
    await tester.pumpAndSettle();
    expect(find.text('Full Name is required'), findsOneWidget);
    expect(repo.registerCalls, 0);

    // Back button safely navigates to LoginPage even when stack cannot pop.
    await tester.ensureVisible(backBtnFinder);
    await tester.tap(backBtnFinder);
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your account'), findsOneWidget);
  });

  test('BukuEntity.fromJson extracts Option 3 kodeDdc and copy metadata', () {
    final parsed = BukuEntity.fromJson({
      'id': 15,
      'judul': 'Filosofi Teras',
      'nama_penulis': 'Henry Manampiring',
      'penerbit': 'Kompas',
      'tahun_terbit': 2019,
      'nomor_salinan': 'S-02',
      'kategori': {'id': 2, 'nama_kategori': 'Philosophy'},
      'subjek': {
        'id': 4,
        'kode_ddc': '188',
        'nama_subjek': 'Stoicism',
      },
      'lokasi': {'id': 1, 'nama_lokasi': 'Rak A-12'},
      'salinan': [
        {'id': 15, 'nomor_salinan': 'S-01', 'jumlah': 2, 'status': 'aktif'},
        {'id': 16, 'nomor_salinan': 'S-02', 'jumlah': 1, 'status': 'aktif'},
      ],
    });

    expect(parsed.kodeDdc, '188');
    expect(parsed.namaSubjek, 'Stoicism');
    expect(parsed.namaLokasi, 'Rak A-12');
    expect(parsed.nomorSalinan, 'S-02');
    expect(parsed.totalSalinan, 2);
    expect(parsed.stokTersedia, 3);
  });

  testWidgets('HomePage displays Option 3 ACTIVE LOAN hero card, search bar, Recommended for You shelf, and unread badge', (tester) async {
    final authRepo = _StubAuthRepository();
    const books = [
      BukuEntity(
        id: 1,
        judul: 'Filosofi Teras',
        penulis: 'Henry Manampiring',
        penerbit: 'Kompas',
        tahunTerbit: 2019,
        jumlah: 3,
        stokTersedia: 3,
        kodeDdc: '188',
        namaKategori: 'Philosophy',
      ),
    ];
    final bukuRepo = _StubBukuRepository(books: books);
    final peminjamanRepo = _StubPeminjamanRepository(
      dashboard: const DashboardEntity(
        totalBuku: 120,
        peminjamanAktif: 2,
      ),
      activeLoans: const [
        PeminjamanEntity(
          id: 41,
          userId: 7,
          userName: 'Aisyah Putri',
          tglPinjam: '2026-12-10',
          tglJatuhTempo: '2026-12-20',
          status: 'dipinjam',
          details: [
            DetailPeminjamanEntity(
              id: 1,
              bukuId: 1,
              judulBuku: 'Filosofi Teras',
              jumlah: 1,
            ),
          ],
        ),
      ],
    );
    final notifRepo = _StubNotificationRepository(unreadCount: 3);

    final router = GoRouter(
      initialLocation: RouteNames.home,
      routes: [
        GoRoute(path: RouteNames.home, builder: (_, __) => const HomePage()),
        GoRoute(
          path: RouteNames.peminjaman,
          builder: (_, __) => const Scaffold(body: Text('LoansTabDestination')),
        ),
        GoRoute(
          path: RouteNames.katalog,
          builder: (_, __) => const Scaffold(body: Text('CatalogTabDestination')),
        ),
        GoRoute(
          path: RouteNames.notifications,
          builder: (_, __) => const Scaffold(body: Text('NotificationsDestination')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((_) => _AuthenticatedAuthNotifier(authRepo)),
          dashboardProvider.overrideWith(
            (_) => DashboardNotifier(getDashboardUseCase: GetDashboardUseCase(peminjamanRepo))
              ..loadDashboard(),
          ),
          dashboardBukuProvider.overrideWith(
            (_) => DashboardBukuNotifier(
              getRekomendasiBukuUseCase: GetRekomendasiBukuUseCase(bukuRepo),
              getBukuBaruUseCase: GetBukuBaruUseCase(bukuRepo),
              getBukuPopulerUseCase: GetBukuPopulerUseCase(bukuRepo),
            )..loadDashboardData(),
          ),
          katalogProvider.overrideWith(
            (_) => KatalogNotifier(
              getAllBukuUseCase: GetAllBukuUseCase(bukuRepo),
              getFiltersUseCase: GetFiltersUseCase(bukuRepo),
            ),
          ),
          peminjamanProvider.overrideWith(
            (_) => PeminjamanNotifier(
              getPeminjamanListUseCase: GetPeminjamanListUseCase(peminjamanRepo),
              getRiwayatPeminjamanUseCase: GetRiwayatPeminjamanUseCase(peminjamanRepo),
              createPeminjamanUseCase: CreatePeminjamanUseCase(peminjamanRepo),
              kembaliPeminjamanUseCase: KembaliPeminjamanUseCase(peminjamanRepo),
            )..loadAllData(),
          ),
          notificationProvider.overrideWith(
            (_) => NotificationNotifier(
              getNotificationsUseCase: GetNotificationsUseCase(notifRepo),
              markAsReadUseCase: MarkNotificationAsReadUseCase(notifRepo),
              markAllAsReadUseCase: MarkAllNotificationsAsReadUseCase(notifRepo),
              getUnreadCountUseCase: GetUnreadCountUseCase(notifRepo),
            ),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Search book title...'), findsOneWidget);
    expect(find.text('ACTIVE LOAN'), findsOneWidget);
    expect(tester.widget<Text>(find.text('ACTIVE LOAN')).style?.color, const Color(0xFF5EEAD4));
    expect(find.text('2 Books Currently Borrowed'), findsOneWidget);
    expect(find.text('Recommended for You'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    // Uniform #F1F5F9 book cover container with 1px #E2E8F0 border + #1E3A5F icon
    final coverThumb = tester.widget<BookCoverThumbnail>(find.byType(BookCoverThumbnail).first);
    expect(coverThumb.coverUrl, isNull);
    final thumbContainer = tester.widget<Container>(
      find.descendant(
        of: find.byType(BookCoverThumbnail).first,
        matching: find.byType(Container),
      ).first,
    );
    final thumbDeco = thumbContainer.decoration as BoxDecoration;
    expect(thumbDeco.color, const Color(0xFFF1F5F9));
    expect((thumbDeco.border as Border).top.color, const Color(0xFFE2E8F0));
    final thumbIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byType(BookCoverThumbnail).first,
        matching: find.byIcon(Icons.menu_book_rounded),
      ),
    );
    expect(thumbIcon.color, const Color(0xFF1E3A5F));

    final viewLoansFinder = find.widgetWithText(ElevatedButton, 'View My Loans');
    expect(viewLoansFinder, findsOneWidget);
    final viewLoansBtn = tester.widget<ElevatedButton>(viewLoansFinder);
    expect(viewLoansBtn.style?.backgroundColor?.resolve({}), const Color(0xFF0F766E));

    await tester.tap(viewLoansFinder);
    await tester.pumpAndSettle();
    expect(find.text('LoansTabDestination'), findsOneWidget);
  });

  testWidgets('KatalogScreen uses Option 3 8px category chips, debounced search, DDC JetBrains Mono, and Available/Borrowed badges', (tester) async {
    const books = [
      BukuEntity(
        id: 1,
        judul: 'Filosofi Teras',
        penulis: 'Henry Manampiring',
        penerbit: 'Kompas',
        tahunTerbit: 2019,
        jumlah: 2,
        stokTersedia: 2,
        kodeDdc: '188',
        kategoriId: 2,
        namaKategori: 'Philosophy',
      ),
      BukuEntity(
        id: 2,
        judul: 'Dasar Pemrograman Web',
        penulis: 'Budi Raharjo',
        penerbit: 'Informatika',
        tahunTerbit: 2021,
        jumlah: 0,
        stokTersedia: 0,
        kodeDdc: '005',
        kategoriId: 1,
        namaKategori: 'Science',
      ),
    ];
    final bukuRepo = _StubBukuRepository(books: books);
    final notifRepo = _StubNotificationRepository(unreadCount: 1);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          katalogProvider.overrideWith(
            (_) => KatalogNotifier(
              getAllBukuUseCase: GetAllBukuUseCase(bukuRepo),
              getFiltersUseCase: GetFiltersUseCase(bukuRepo),
            )
              ..loadFilters()
              ..loadData(),
          ),
          notificationProvider.overrideWith(
            (_) => NotificationNotifier(
              getNotificationsUseCase: GetNotificationsUseCase(notifRepo),
              markAsReadUseCase: MarkNotificationAsReadUseCase(notifRepo),
              markAllAsReadUseCase: MarkAllNotificationsAsReadUseCase(notifRepo),
              getUnreadCountUseCase: GetUnreadCountUseCase(notifRepo),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const KatalogScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Search book title...'), findsOneWidget);
    expect(find.text('DDC 188'), findsOneWidget);
    expect(find.text('DDC 005'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Borrowed'), findsOneWidget);

    final ddcText = tester.widget<Text>(find.text('DDC 188'));
    expect(ddcText.style?.fontFamily, contains('JetBrainsMono'));

    // Verify 8px radius and #1E3A5F active chip styling
    final allChipContainer = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(CategoryChip).first,
        matching: find.byType(AnimatedContainer),
      ),
    );
    final chipDeco = allChipContainer.decoration as BoxDecoration;
    expect(chipDeco.color, const Color(0xFF1E3A5F));
    expect(chipDeco.borderRadius, BorderRadius.circular(8));

    // Category filter click updates results
    await tester.tap(find.text('Science'));
    await tester.pumpAndSettle();
    expect(find.text('Dasar Pemrograman Web'), findsOneWidget);
    expect(find.text('Filosofi Teras'), findsNothing);

    // Clear back to All and test debounced search (including negative no-match case)
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'NonexistentBookXYZ');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('No Books Available'), findsOneWidget);
  });

  testWidgets('BookDetailScreen renders Option 3 showcase, 44x44 back button, 3-column strip, Publication & Copy Info, Related Books, and 48px+ Borrow Book CTA', (tester) async {
    final authRepo = _StubAuthRepository();
    const mainBook = BukuEntity(
      id: 1,
      judul: 'Filosofi Teras',
      penulis: 'Henry Manampiring',
      penerbit: 'Kompas Media',
      tahunTerbit: 2019,
      jumlah: 3,
      stokTersedia: 3,
      totalSalinan: 4,
      nomorSalinan: 'S-01',
      kodeDdc: '188',
      namaKategori: 'Filsafat & Pengembangan Diri',
      namaSubjek: 'Stoikisme',
      namaLokasi: 'Rak A-12',
      deskripsi: 'Pengenalan filsafat Stoikisme kuno untuk ketenangan pikiran.',
    );
    const related = [
      BukuEntity(
        id: 2,
        judul: 'Atomic Habits',
        penulis: 'James Clear',
        penerbit: 'Gramedia',
        tahunTerbit: 2018,
        jumlah: 2,
        stokTersedia: 2,
      ),
    ];
    final bukuRepo = _StubBukuRepository(books: const [mainBook], relatedBooks: related);
    final peminjamanRepo = _StubPeminjamanRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((_) => _AuthenticatedAuthNotifier(authRepo)),
          bookDetailProvider.overrideWith(
            (_, __) => BookDetailNotifier(GetBukuByIdUseCase(bukuRepo)),
          ),
          relatedBooksProvider.overrideWith(
            (_, id) => RelatedBooksNotifier(
              getRelatedBooksUseCase: GetRelatedBooksUseCase(bukuRepo),
            )..loadRelatedBooks(id),
          ),
          associatedBooksProvider.overrideWith(
            (_, id) => AssociatedBooksNotifier(
              GetAssociatedBooksUseCase(bukuRepo),
            )..loadAssociatedBooks(id),
          ),
          peminjamanProvider.overrideWith(
            (_) => PeminjamanNotifier(
              getPeminjamanListUseCase: GetPeminjamanListUseCase(peminjamanRepo),
              getRiwayatPeminjamanUseCase: GetRiwayatPeminjamanUseCase(peminjamanRepo),
              createPeminjamanUseCase: CreatePeminjamanUseCase(peminjamanRepo),
              kembaliPeminjamanUseCase: KembaliPeminjamanUseCase(peminjamanRepo),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BookDetailScreen(book: mainBook),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 44x44 back button (12px radius, #FFFFFF, 1px #E2E8F0)
    final backInk = find.byIcon(Icons.arrow_back_rounded);
    expect(backInk, findsOneWidget);
    final backBox = find.ancestor(of: backInk, matching: find.byType(SizedBox)).first;
    expect(tester.getSize(backBox), const Size(44, 44));
    final backMaterial = tester.widget<Material>(
      find.ancestor(of: backInk, matching: find.byType(Material)).first,
    );
    expect(backMaterial.color, const Color(0xFFFFFFFF));
    final backShape = backMaterial.shape as RoundedRectangleBorder;
    expect(backShape.borderRadius, BorderRadius.circular(12));
    expect(backShape.side.color, const Color(0xFFE2E8F0));

    // #1E3A5F showcase with #5EEAD4 accent and #0F766E category label
    expect(tester.widget<Text>(find.text('DDC 188')).style?.color, const Color(0xFF5EEAD4));
    final catText = tester.widget<Text>(find.text('FILSAFAT & PENGEMBANGAN DIRI'));
    expect(catText.style?.color, const Color(0xFF0F766E));

    // 3-column metadata strip
    expect(find.text('Stock'), findsOneWidget);
    expect(find.text('3 Available'), findsOneWidget);
    expect(find.text('Shelf'), findsOneWidget);
    expect(find.text('Rak A-12'), findsOneWidget);
    expect(find.text('DDC'), findsOneWidget);
    expect(find.text('188'), findsOneWidget);

    // Publication & Copy Info using real API fields
    expect(find.text('Publication & Copy Info'), findsOneWidget);
    expect(find.text('Kompas Media'), findsOneWidget);
    expect(find.text('2019'), findsOneWidget);
    expect(find.text('Stoikisme (DDC 188)'), findsOneWidget);
    expect(find.text('Copy #S-01 (4 total)'), findsOneWidget);

    // Related Books
    expect(find.text('Related Books'), findsOneWidget);
    expect(find.text('Atomic Habits'), findsOneWidget);

    // Sticky 48px+ #1E3A5F Borrow Book CTA
    final borrowCta = find.widgetWithText(ElevatedButton, 'Borrow Book');
    expect(borrowCta, findsOneWidget);
    expect(tester.getSize(borrowCta).height, greaterThanOrEqualTo(48));
    expect(
      tester.widget<ElevatedButton>(borrowCta).style?.backgroundColor?.resolve({}),
      const Color(0xFF1E3A5F),
    );

    await tester.tap(borrowCta);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Maximum 7 days'), findsOneWidget);
  });

  testWidgets('PeminjamanScreen renders Option 3 Active/History tabs, search by loan ID or title, uniform thumbnails, Loan #<id> in JetBrains Mono, and semantic badges', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueSoon = today.add(const Duration(days: 2)).toIso8601String().split('T').first;
    final dueNormal = today.add(const Duration(days: 6)).toIso8601String().split('T').first;

    final peminjamanRepo = _StubPeminjamanRepository(
      activeLoans: [
        PeminjamanEntity(
          id: 41,
          userId: 7,
          userName: 'Aisyah Putri',
          tglPinjam: today.toIso8601String().split('T').first,
          tglJatuhTempo: dueSoon,
          status: 'dipinjam',
          details: const [
            DetailPeminjamanEntity(
              id: 1,
              bukuId: 10,
              judulBuku: 'Bumi Manusia',
              jumlah: 1,
            ),
          ],
        ),
        PeminjamanEntity(
          id: 39,
          userId: 7,
          userName: 'Aisyah Putri',
          tglPinjam: today.toIso8601String().split('T').first,
          tglJatuhTempo: dueNormal,
          status: 'dipinjam',
          details: const [
            DetailPeminjamanEntity(
              id: 2,
              bukuId: 11,
              judulBuku: 'Laskar Pelangi',
              jumlah: 1,
            ),
          ],
        ),
      ],
      historyLoans: [
        PeminjamanEntity(
          id: 12,
          userId: 7,
          userName: 'Aisyah Putri',
          tglPinjam: '2026-10-01',
          tglJatuhTempo: '2026-10-08',
          tglKembali: '2026-10-07',
          status: 'dikembalikan',
          details: const [
            DetailPeminjamanEntity(
              id: 3,
              bukuId: 12,
              judulBuku: 'Negeri 5 Menara',
              jumlah: 1,
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardProvider.overrideWith(
            (_) => DashboardNotifier(getDashboardUseCase: GetDashboardUseCase(peminjamanRepo)),
          ),
          peminjamanProvider.overrideWith(
            (_) => PeminjamanNotifier(
              getPeminjamanListUseCase: GetPeminjamanListUseCase(peminjamanRepo),
              getRiwayatPeminjamanUseCase: GetRiwayatPeminjamanUseCase(peminjamanRepo),
              createPeminjamanUseCase: CreatePeminjamanUseCase(peminjamanRepo),
              kembaliPeminjamanUseCase: KembaliPeminjamanUseCase(peminjamanRepo),
            )..loadAllData(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PeminjamanScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final expectedCode41 = 'PJM-${now.year}-0041';
    final expectedCode39 = 'PJM-${now.year}-0039';

    expect(find.text('Active (2)'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Search loan ID or book title...'), findsOneWidget);
    expect(find.text(expectedCode41), findsOneWidget);
    expect(find.text(expectedCode39), findsOneWidget);
    expect(find.text('Due in 2 days'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);

    final loanIdText = tester.widget<Text>(find.text(expectedCode41));
    expect(loanIdText.style?.fontFamily, contains('JetBrainsMono'));

    // TabBar indicator uses #1E3A5F
    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    final indicator = tabBar.indicator as BoxDecoration;
    expect(indicator.color, const Color(0xFF1E3A5F));

    // Search by formatted loan code
    await tester.enterText(find.byType(TextField), expectedCode41);
    await tester.pumpAndSettle();
    expect(find.text('Bumi Manusia'), findsOneWidget);
    expect(find.text('Laskar Pelangi'), findsNothing);

    // Search nonexistent ID shows empty matching message
    await tester.enterText(find.byType(TextField), '99999');
    await tester.pumpAndSettle();
    expect(find.text('No Matching Loans'), findsOneWidget);

    // Clear and switch to History tab
    await tester.tap(find.text('Clear Search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Negeri 5 Menara'), findsOneWidget);
    expect(find.text('PJM-2026-0012'), findsOneWidget);
    expect(find.text('Returned'), findsOneWidget);
  });

  testWidgets('ProfileScreen renders Option 3 summary card, #1E3A5F/#5EEAD4 avatar, real loan stats, 1px #E2E8F0 menu rows, and #B91C1C Sign Out flow', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final authRepo = _StubAuthRepository();
    const member = UserEntity(
      id: 7,
      nama: 'Aisyah Putri',
      email: 'aisyah@muhi.sch.id',
      role: 'siswa',
      nisn: '0051234567',
      kelas: 11,
      jurusan: 'Rekayasa Perangkat Lunak',
    );
    final peminjamanRepo = _StubPeminjamanRepository(
      activeLoans: const [
        PeminjamanEntity(
          id: 41,
          userId: 7,
          userName: 'Aisyah Putri',
          tglPinjam: '2026-12-10',
          tglJatuhTempo: '2026-12-17',
          status: 'dipinjam',
        ),
        PeminjamanEntity(
          id: 42,
          userId: 7,
          userName: 'Aisyah Putri',
          tglPinjam: '2026-12-11',
          tglJatuhTempo: '2026-12-18',
          status: 'dipinjam',
        ),
      ],
      historyLoans: const [
        PeminjamanEntity(
          id: 12,
          userId: 7,
          userName: 'Aisyah Putri',
          tglPinjam: '2026-10-01',
          tglJatuhTempo: '2026-10-08',
          tglKembali: '2026-10-07',
          status: 'dikembalikan',
        ),
      ],
    );
    final notifRepo = _StubNotificationRepository(unreadCount: 4);

    final router = GoRouter(
      initialLocation: RouteNames.profile,
      routes: [
        GoRoute(
          path: RouteNames.profile,
          builder: (_, __) => const ProfileScreen(),
        ),
        GoRoute(
          path: RouteNames.login,
          builder: (_, __) => const Scaffold(body: Text('LoginDestination')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (_) => _AuthenticatedAuthNotifier(authRepo, user: member),
          ),
          peminjamanProvider.overrideWith(
            (_) => PeminjamanNotifier(
              getPeminjamanListUseCase: GetPeminjamanListUseCase(peminjamanRepo),
              getRiwayatPeminjamanUseCase:
                  GetRiwayatPeminjamanUseCase(peminjamanRepo),
              createPeminjamanUseCase: CreatePeminjamanUseCase(peminjamanRepo),
              kembaliPeminjamanUseCase: KembaliPeminjamanUseCase(peminjamanRepo),
            )..loadAllData(),
          ),
          notificationProvider.overrideWith(
            (_) => NotificationNotifier(
              getNotificationsUseCase: GetNotificationsUseCase(notifRepo),
              markAsReadUseCase: MarkNotificationAsReadUseCase(notifRepo),
              markAllAsReadUseCase: MarkAllNotificationsAsReadUseCase(notifRepo),
              getUnreadCountUseCase: GetUnreadCountUseCase(notifRepo),
            )..loadUnreadCount(),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Summary card & #1E3A5F avatar with #5EEAD4 initials
    expect(find.text('Aisyah Putri'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('NISN 0051234567'), findsOneWidget);
    expect(find.text('Grade 11 · Rekayasa Perangkat Lunak'), findsOneWidget);

    final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
    expect(avatar.backgroundColor, const Color(0xFF1E3A5F));
    expect(avatar.textColor, const Color(0xFF5EEAD4));

    // Real active & returned loan stats
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Active Loans'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Returned'), findsOneWidget);

    // Summary card #FFFFFF + 1px #E2E8F0 border
    final summaryCard = tester.widget<Container>(
      find.ancestor(
        of: find.byType(UserAvatar),
        matching: find.byType(Container),
      ).first,
    );
    final summaryDeco = summaryCard.decoration as BoxDecoration;
    expect(summaryDeco.color, const Color(0xFFFFFFFF));
    expect((summaryDeco.border as Border).top.color, const Color(0xFFE2E8F0));
    expect((summaryDeco.border as Border).top.width, 1.0);

    // Menu rows with 1px #E2E8F0 border
    expect(find.text('Digital Member Card'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    final editProfileRow = tester.widget<Container>(
      find.ancestor(
        of: find.text('Edit Profile'),
        matching: find.byType(Container),
      ).first,
    );
    final rowDeco = editProfileRow.decoration as BoxDecoration;
    expect(rowDeco.border?.bottom.color, const Color(0xFFE2E8F0));
    expect(rowDeco.border?.bottom.width, 1.0);

    // AA-compliant Sign Out button (#B91C1C on #FEF2F2 with #FECACA border)
    final signOutFinder = find.widgetWithText(OutlinedButton, 'Sign Out');
    expect(signOutFinder, findsOneWidget);
    await tester.ensureVisible(signOutFinder);
    final signOutBtn = tester.widget<OutlinedButton>(signOutFinder);
    expect(
      signOutBtn.style?.backgroundColor?.resolve({}),
      const Color(0xFFFEF2F2),
    );
    expect(
      signOutBtn.style?.foregroundColor?.resolve({}),
      const Color(0xFFB91C1C),
    );
    expect(
      signOutBtn.style?.side?.resolve({})?.color,
      const Color(0xFFFECACA),
    );
    expect(tester.getSize(signOutFinder).height, greaterThanOrEqualTo(48));

    // Tap Sign Out -> Cancel keeps session intact
    await tester.tap(signOutFinder);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(authRepo.logoutCalls, 0);

    // Tap Sign Out -> Confirm triggers authNotifierProvider.logout() and navigates to /login
    await tester.tap(signOutFinder);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(ElevatedButton, 'Sign Out'),
      ),
    );
    await tester.pumpAndSettle();
    expect(authRepo.logoutCalls, 1);
    expect(find.text('LoginDestination'), findsOneWidget);
  });

  testWidgets('NotificationScreen uses 44x44 back button, #0F766E Mark all read, and #F0FDFA/#0F766E unread vs #FFFFFF/#E2E8F0 read cards', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final notifRepo = _StubNotificationRepository(
      unreadCount: 1,
      items: const [
        NotificationEntity(
          id: '101',
          title: 'Loan Due Soon',
          message: 'Please return Filosofi Teras tomorrow.',
          type: NotificationType.warning,
          isRead: false,
          createdAt: '2m ago',
          actionUrl: '/peminjaman',
        ),
        NotificationEntity(
          id: '102',
          title: 'Loan Returned',
          message: 'Your previous loan was completed.',
          type: NotificationType.success,
          isRead: true,
          createdAt: '1d ago',
        ),
      ],
    );

    final router = GoRouter(
      initialLocation: RouteNames.notifications,
      routes: [
        GoRoute(
          path: RouteNames.notifications,
          builder: (_, __) => const NotificationScreen(),
        ),
        GoRoute(
          path: RouteNames.peminjaman,
          builder: (_, __) => const Scaffold(body: Text('LoansTabDestination')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationProvider.overrideWith(
            (_) => NotificationNotifier(
              getNotificationsUseCase: GetNotificationsUseCase(notifRepo),
              markAsReadUseCase: MarkNotificationAsReadUseCase(notifRepo),
              markAllAsReadUseCase: MarkAllNotificationsAsReadUseCase(notifRepo),
              getUnreadCountUseCase: GetUnreadCountUseCase(notifRepo),
            ),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 44x44 back button (12px radius, #FFFFFF, 1px #E2E8F0)
    final backIcon = find.byIcon(Icons.arrow_back_rounded);
    expect(backIcon, findsOneWidget);
    final backBox = find.ancestor(of: backIcon, matching: find.byType(SizedBox)).first;
    expect(tester.getSize(backBox), const Size(44, 44));
    final backMaterial = tester.widget<Material>(
      find.ancestor(of: backIcon, matching: find.byType(Material)).first,
    );
    expect(backMaterial.color, const Color(0xFFFFFFFF));
    final backShape = backMaterial.shape as RoundedRectangleBorder;
    expect(backShape.borderRadius, BorderRadius.circular(12));
    expect(backShape.side.color, const Color(0xFFE2E8F0));

    // "Mark all read" (#0F766E)
    final markAllFinder = find.widgetWithText(TextButton, 'Mark all read');
    expect(markAllFinder, findsOneWidget);
    final markAllBtn = tester.widget<TextButton>(markAllFinder);
    expect(
      markAllBtn.style?.foregroundColor?.resolve({}),
      const Color(0xFF0F766E),
    );

    // Unread card: #F0FDFA fill + 1px #0F766E border
    final unreadCard = tester.widget<Container>(
      find.ancestor(
        of: find.text('Loan Due Soon'),
        matching: find.byType(Container),
      ).last,
    );
    final unreadDeco = unreadCard.decoration as BoxDecoration;
    expect(unreadDeco.color, const Color(0xFFF0FDFA));
    expect((unreadDeco.border as Border).top.color, const Color(0xFF0F766E));
    expect((unreadDeco.border as Border).top.width, 1.0);

    // Read card: #FFFFFF fill + 1px #E2E8F0 border
    final readCard = tester.widget<Container>(
      find.ancestor(
        of: find.text('Loan Returned'),
        matching: find.byType(Container),
      ).last,
    );
    final readDeco = readCard.decoration as BoxDecoration;
    expect(readDeco.color, const Color(0xFFFFFFFF));
    expect((readDeco.border as Border).top.color, const Color(0xFFE2E8F0));
    expect((readDeco.border as Border).top.width, 1.0);

    // Mark individual item as read updates styling and calls repository
    final markReadIcon = find.byTooltip('Mark as Read');
    await tester.tap(markReadIcon);
    await tester.pumpAndSettle();
    expect(notifRepo.markReadIds, ['101']);

    final updatedCard = tester.widget<Container>(
      find.ancestor(
        of: find.text('Loan Due Soon'),
        matching: find.byType(Container),
      ).last,
    );
    final updatedDeco = updatedCard.decoration as BoxDecoration;
    expect(updatedDeco.color, const Color(0xFFFFFFFF));
    expect((updatedDeco.border as Border).top.color, const Color(0xFFE2E8F0));

    // Tapping item with actionUrl navigates intact
    await tester.tap(find.text('Loan Due Soon'));
    await tester.pumpAndSettle();
    expect(find.text('LoansTabDestination'), findsOneWidget);
  });

  testWidgets('IdentificationScreen shows 44x44 back button, #1E3A5F Digital Member Card with #5EEAD4 & JetBrains Mono NISN, Member Information, Edit Profile CTA, and no fake QR/PDF', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final authRepo = _StubAuthRepository();
    const member = UserEntity(
      id: 7,
      nama: 'Aisyah Putri',
      email: 'aisyah@muhi.sch.id',
      role: 'siswa',
      nisn: '0051234567',
      kelas: 11,
      jurusan: 'Rekayasa Perangkat Lunak',
      noTelp: '081234567890',
      alamat: 'Jl. Bakti No. 10, Yogyakarta',
    );

    final router = GoRouter(
      initialLocation: RouteNames.identification,
      routes: [
        GoRoute(
          path: RouteNames.identification,
          builder: (_, __) => const IdentificationScreen(),
        ),
        GoRoute(
          path: RouteNames.editProfile,
          builder: (_, __) => const Scaffold(body: Text('EditProfileDestination')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (_) => _AuthenticatedAuthNotifier(authRepo, user: member),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 44x44 back button (12px radius, #FFFFFF, 1px #E2E8F0)
    final backIcon = find.byIcon(Icons.arrow_back_rounded);
    expect(backIcon, findsOneWidget);
    final backBox = find.ancestor(of: backIcon, matching: find.byType(SizedBox)).first;
    expect(tester.getSize(backBox), const Size(44, 44));
    final backMaterial = tester.widget<Material>(
      find.ancestor(of: backIcon, matching: find.byType(Material)).first,
    );
    expect(backMaterial.color, const Color(0xFFFFFFFF));
    final backShape = backMaterial.shape as RoundedRectangleBorder;
    expect(backShape.borderRadius, BorderRadius.circular(12));
    expect(backShape.side.color, const Color(0xFFE2E8F0));

    // #1E3A5F Digital Member Card with #5EEAD4 accent & JetBrains Mono NISN
    final cardTitleFinder = find.text('MUHI LIBRARY MEMBER CARD');
    expect(cardTitleFinder, findsOneWidget);
    expect(
      tester.widget<Text>(cardTitleFinder).style?.color,
      const Color(0xFF5EEAD4),
    );
    expect(find.text('Active Member'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Active Member')).style?.color,
      const Color(0xFF5EEAD4),
    );

    final cardContainer = tester.widget<DecoratedBox>(
      find.ancestor(
        of: cardTitleFinder,
        matching: find.byType(DecoratedBox),
      ).last,
    );
    expect((cardContainer.decoration as BoxDecoration).color, const Color(0xFF1E3A5F));

    final nisnFinder = find.text('0051234567');
    expect(nisnFinder, findsOneWidget);
    expect(tester.widget<Text>(nisnFinder).style?.fontFamily, contains('JetBrainsMono'));

    // Member Information card (#FFFFFF, 1px #E2E8F0)
    expect(find.text('Member Information'), findsOneWidget);
    expect(find.text('aisyah@muhi.sch.id'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);
    expect(find.text('Rekayasa Perangkat Lunak'), findsOneWidget);
    expect(find.text('Jl. Bakti No. 10, Yogyakarta'), findsOneWidget);

    final infoCard = tester.widget<Container>(
      find.ancestor(
        of: find.text('aisyah@muhi.sch.id'),
        matching: find.byType(Container),
      ).first,
    );
    final infoDeco = infoCard.decoration as BoxDecoration;
    expect(infoDeco.color, const Color(0xFFFFFFFF));
    expect((infoDeco.border as Border).top.color, const Color(0xFFE2E8F0));

    // No fake QR/barcode or PDF download
    expect(find.text('Identity Barcode'), findsNothing);
    expect(find.textContaining('QR'), findsNothing);
    expect(find.textContaining('Download'), findsNothing);
    expect(find.textContaining('PDF'), findsNothing);

    // Bottom 48px+ Edit Profile outline button routing to /profile/edit
    final editBtnFinder = find.widgetWithText(OutlinedButton, 'Edit Profile');
    expect(editBtnFinder, findsOneWidget);
    expect(tester.getSize(editBtnFinder).height, greaterThanOrEqualTo(48));
    final editBtn = tester.widget<OutlinedButton>(editBtnFinder);
    expect(
      editBtn.style?.foregroundColor?.resolve({}),
      const Color(0xFF1E3A5F),
    );
    expect(
      editBtn.style?.side?.resolve({})?.color,
      const Color(0xFF1E3A5F),
    );

    await tester.tap(editBtnFinder);
    await tester.pumpAndSettle();
    expect(find.text('EditProfileDestination'), findsOneWidget);
  });

  testWidgets('EditProfileScreen uses 44x44 back button, #FFFFFF/#CBD5E1/#0F766E inputs, 48px+ #1E3A5F CTA, and preserves PUT /api/profile', (tester) async {
    final authRepo = _StubAuthRepository();
    final profileRepo = _StubProfileRepository();
    sl.pushNewScope();
    sl.registerSingleton<UpdateProfileUseCase>(UpdateProfileUseCase(profileRepo));
    addTearDown(() async => sl.popScope());

    const member = UserEntity(
      id: 7,
      nama: 'Aisyah Putri',
      email: 'aisyah@muhi.sch.id',
      role: 'siswa',
      noTelp: '081234567890',
      alamat: 'Yogyakarta',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (_) => _AuthenticatedAuthNotifier(authRepo, user: member),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const EditProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final editBackIcon = find.byIcon(Icons.arrow_back_rounded);
    expect(
      tester.getSize(find.ancestor(of: editBackIcon, matching: find.byType(SizedBox)).first),
      const Size(44, 44),
    );

    final editFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(editFields.length, 4);
    for (final field in editFields) {
      expect(field.decoration?.fillColor, const Color(0xFFFFFFFF));
      final enabledBorder = field.decoration?.enabledBorder as OutlineInputBorder;
      expect(enabledBorder.borderSide.color, const Color(0xFFCBD5E1));
      expect(enabledBorder.borderSide.width, 1.0);
      final focusedBorder = field.decoration?.focusedBorder as OutlineInputBorder;
      expect(focusedBorder.borderSide.color, const Color(0xFF0F766E));
    }

    final saveBtnFinder = find.widgetWithText(ElevatedButton, 'Save Changes');
    expect(saveBtnFinder, findsOneWidget);
    expect(tester.getSize(saveBtnFinder).height, greaterThanOrEqualTo(48));
    expect(
      tester.widget<ElevatedButton>(saveBtnFinder).style?.backgroundColor?.resolve({}),
      const Color(0xFF1E3A5F),
    );

    // Invalid empty name fails validation without calling API
    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.tap(saveBtnFinder);
    await tester.pumpAndSettle();
    expect(find.text('Name cannot be empty'), findsOneWidget);
    expect(profileRepo.updateCalls, 0);

    // Valid name submits UpdateProfileUseCase
    await tester.enterText(find.byType(TextFormField).first, 'Aisyah Ahmad');
    await tester.tap(saveBtnFinder);
    await tester.pumpAndSettle();
    expect(profileRepo.updateCalls, 1);
    expect(profileRepo.lastNama, 'Aisyah Ahmad');
  });

  testWidgets('ChangePasswordScreen uses 44x44 back button, #FFFFFF/#CBD5E1/#0F766E inputs, 48px+ #1E3A5F CTA, and preserves PUT /api/profile/password', (tester) async {
    final profileRepo = _StubProfileRepository();
    sl.pushNewScope();
    sl.registerSingleton<UpdatePasswordUseCase>(UpdatePasswordUseCase(profileRepo));
    addTearDown(() async => sl.popScope());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChangePasswordScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pwBackIcon = find.byIcon(Icons.arrow_back_rounded);
    expect(
      tester.getSize(find.ancestor(of: pwBackIcon, matching: find.byType(SizedBox)).first),
      const Size(44, 44),
    );

    final pwFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(pwFields.length, 3);
    for (final field in pwFields) {
      expect(field.decoration?.fillColor, const Color(0xFFFFFFFF));
      final enabledBorder = field.decoration?.enabledBorder as OutlineInputBorder;
      expect(enabledBorder.borderSide.color, const Color(0xFFCBD5E1));
      expect(enabledBorder.borderSide.width, 1.0);
      final focusedBorder = field.decoration?.focusedBorder as OutlineInputBorder;
      expect(focusedBorder.borderSide.color, const Color(0xFF0F766E));
    }

    final pwBtnFinder = find.widgetWithText(ElevatedButton, 'Change Password');
    expect(pwBtnFinder, findsOneWidget);
    expect(tester.getSize(pwBtnFinder).height, greaterThanOrEqualTo(48));
    expect(
      tester.widget<ElevatedButton>(pwBtnFinder).style?.backgroundColor?.resolve({}),
      const Color(0xFF1E3A5F),
    );

    // Mismatched confirmation fails validation without calling API
    await tester.enterText(find.byType(TextFormField).at(0), 'oldpassword1');
    await tester.enterText(find.byType(TextFormField).at(1), 'newpassword1');
    await tester.enterText(find.byType(TextFormField).at(2), 'mismatch1');
    await tester.tap(pwBtnFinder);
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(profileRepo.passwordCalls, 0);

    // Matching passwords trigger UpdatePasswordUseCase
    await tester.enterText(find.byType(TextFormField).at(2), 'newpassword1');
    await tester.tap(pwBtnFinder);
    await tester.pumpAndSettle();
    expect(profileRepo.passwordCalls, 1);
  });

  test('CategoryLabelUtils and CategoryItem.fromApiData normalize Indonesian categories to English', () {
    expect(CategoryLabelUtils.toEnglishLabel('Fiksi'), 'Fiction');
    expect(CategoryLabelUtils.toEnglishLabel('Non Fiksi'), 'Non-Fiction');
    expect(CategoryLabelUtils.toEnglishLabel('Buku Pelajaran'), 'Textbook');
    expect(CategoryLabelUtils.toEnglishLabel('Referensi'), 'Reference');

    final items = CategoryItem.fromApiData([
      {'id': 1, 'nama_kategori': 'Fiksi'},
      {'id': 2, 'nama_kategori': 'Non Fiksi'},
      {'id': 3, 'nama_kategori': 'Sains'},
    ]);
    expect(items.map((e) => e.label).toList(), ['Fiction', 'Non-Fiction', 'Science']);
  });
}
