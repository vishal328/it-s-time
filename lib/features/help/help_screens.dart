// S-04 help and content in the app. S29 Help & support (prototype `help`): the greeting card, the
// articles from the server and Contact support; an article; a CMS page (Terms, Privacy, Community
// guidelines, Safety center) in the simple formatting; Contact support (subject and message) and
// your tickets with their replies. Texts come from the server in the phone's language.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/ui/empty_state.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/time_ago.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/icon_text.dart';
import '../../core/ui/simple_markdown.dart';
import '../../core/ui/ui_state.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../../core/ui/vibra_text_field.dart';
import '../../core/ui/vibra_toast.dart';
import '../auth/presentation/welcome_screen.dart' show legalLinkOpenerProvider;
import '../profile/data/me_controller.dart';

const helpRoute = '/help';
const contactRoute = '/help/contact';
const ticketsRoute = '/help/tickets';
String articleRoute(int id) => '/help/articles/$id';
String pageRoute(String key) => '/pages/$key';
String ticketRoute(String id) => '/help/tickets/$id';

Future<T> _call<T>(Future<Response<T>> Function() f) async {
  try {
    return (await f()).data as T;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}

final helpCenterProvider = FutureProvider.autoDispose<HelpCenter>(
  (ref) => _call(() => ref.read(apiProvider).help.getHelpCenter()),
  retry: retryOnlyTransient,
);
final helpArticleProvider = FutureProvider.autoDispose.family<HelpArticle, int>(
  (ref, id) => _call(() => ref.read(apiProvider).help.getHelpArticle(id: '$id')),
  retry: retryOnlyTransient,
);
final cmsPageProvider = FutureProvider.autoDispose.family<CmsPage, String>(
  (ref, key) => _call(() => ref.read(apiProvider).help.getPage(key: GetPageKey.fromJson(key))),
  retry: retryOnlyTransient,
);
final myTicketsProvider = FutureProvider.autoDispose<SupportTicketPage>(
  (ref) => _call(() => ref.read(apiProvider).help.listSupportTickets(limit: 50)),
  retry: retryOnlyTransient,
);

class TicketController extends AsyncNotifier<SupportTicketDetail> {
  TicketController(this.id);
  final String id;

  @override
  Future<SupportTicketDetail> build() => _call(() => ref.read(apiProvider).help.getSupportTicket(id: id));

  Future<void> send(String text) async {
    state = AsyncData(
      await _call(
        () => ref
            .read(apiProvider)
            .help
            .addSupportMessage(
              id: id,
              body: SupportMessageBody(body: text),
            ),
      ),
    );
  }
}

final ticketProvider = AsyncNotifierProvider.autoDispose.family<TicketController, SupportTicketDetail, String>(
  TicketController.new,
  retry: retryOnlyTransient,
);

/// A sub-header screen with a loader or an error while [async] loads.
class _Shell extends StatelessWidget {
  const _Shell({required this.title, required this.child, this.footer});
  final String title;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: title, onBack: () => Navigator.of(context).pop()),
            Expanded(child: child),
            ?footer,
          ],
        ),
      ),
    );
  }
}

Widget _loading<T>(BuildContext context, AsyncValue<T> async, Widget Function(T value) builder) {
  final c = context.colors;
  return switch (async) {
    AsyncValue(:final value?) => builder(value),
    AsyncError() => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          context.t('help.loadError'),
          textAlign: TextAlign.center,
          style: VibraType.body.copyWith(color: c.muted),
        ),
      ),
    ),
    _ => const Center(child: VibraLoader()),
  };
}

class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final name = ref.watch(meProvider).value?.me.displayName;
    return _Shell(
      title: context.t('help.title'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
        children: [
          // .card on the gradient: "Hi {name}", "How can we help?"
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(22)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconText(
                  VIcons.wave,
                  context.t('help.hi', {'name': name ?? context.t('help.there')}),
                  trailing: true,
                  style: VibraType.headline.copyWith(color: c.onPrimary),
                ),
                const SizedBox(height: 4),
                Text(context.t('help.howCanWeHelp'), style: VibraType.body.copyWith(color: c.onPrimary.withValues(alpha: .85))),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _loading(
            context,
            ref.watch(helpCenterProvider),
            (h) => VibraCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, a) in h.categories.expand((x) => x.articles).indexed) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                    InkWell(
                      key: Key('help-article-${a.id}'),
                      onTap: () => context.push(articleRoute(a.id)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(a.title, style: VibraType.bodyStrong.copyWith(color: c.ink)),
                            ),
                            VIcon(VIcons.chev, size: 18, color: c.subtle),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          VibraButton(
            key: const Key('help-contact'),
            label: context.t('help.contact'),
            variant: VibraButtonVariant.gradient,
            icon: VIcon(VIcons.comment, size: 20, color: c.onPrimary),
            onPressed: () => context.push(contactRoute),
          ),
          const SizedBox(height: 10),
          VibraButton(
            key: const Key('help-tickets'),
            label: context.t('help.myTickets'),
            variant: VibraButtonVariant.white,
            onPressed: () => context.push(ticketsRoute),
          ),
          // BR-09: the public pages (the same ones the stores link to), in an in-app browser.
          if (ref.watch(launchStateProvider.select((s) => s.config?.config.legal)) case final legal?) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 22, 8, 8),
              child: Text(context.t('help.policies').toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
            ),
            VibraCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, (key, label, url)) in [
                    ('support', 'help.link.support', legal.supportUrl),
                    ('privacy', 'settings.privacyPolicy', legal.privacyUrl),
                    ('terms', 'settings.terms', legal.termsUrl),
                    ('guidelines', 'settings.guidelines', legal.guidelinesUrl),
                    ('delete', 'help.link.delete', legal.deleteAccountUrl),
                  ].indexed) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                    InkWell(
                      key: Key('help-link-$key'),
                      onTap: () async {
                        final ok = await ref.read(legalLinkOpenerProvider)(Uri.parse(url)).catchError((Object _) => false);
                        if (!ok && context.mounted) VibraToast.show(context, context.t('auth.error.link'));
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(context.t(label), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                            ),
                            VIcon(VIcons.chev, size: 18, color: c.subtle),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ArticleScreen extends ConsumerWidget {
  const ArticleScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return _Shell(
      title: context.t('help.title'),
      child: _loading(
        context,
        ref.watch(helpArticleProvider(id)),
        (a) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
          children: [
            Text(a.title, style: VibraType.titleSmall.copyWith(color: c.ink)),
            const SizedBox(height: 12),
            SimpleMarkdown(a.body),
          ],
        ),
      ),
    );
  }
}

class PageScreen extends ConsumerWidget {
  const PageScreen({super.key, required this.pageKey});
  final String pageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(cmsPageProvider(pageKey));
    return _Shell(
      title: async.value?.title ?? '',
      child: _loading(
        context,
        async,
        (p) => ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 30), children: [SimpleMarkdown(p.body)]),
      ),
    );
  }
}

class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key});

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> with UiStateMixin {
  final _subject = TextEditingController();
  final _body = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final subject = _subject.text.trim(), body = _body.text.trim();
    if (subject.isEmpty || body.isEmpty) {
      VibraToast.show(context, context.t('help.fillBoth'));
      return;
    }
    ui.update(() => _busy = true);
    try {
      final version = await ref.read(appVersionProvider.future).catchError((Object _) => '');
      final t = await _call(
        () => ref
            .read(apiProvider)
            .help
            .openSupportTicket(
              body: NewSupportTicket(subject: subject, body: body, appVersion: version.isEmpty ? null : version),
            ),
      );
      ref.invalidate(myTicketsProvider);
      if (mounted) {
        VibraToast.show(context, context.t('help.sent'));
        context.pushReplacement(ticketRoute(t.id));
      }
    } on ApiException catch (e) {
      if (mounted) VibraToast.show(context, context.t(e.code == 'TOO_MANY_TICKETS' ? 'help.tooMany' : 'help.sendError'));
    } finally {
      if (mounted) ui.update(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Shell(
      title: context.t('help.contact'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          Text(context.t('help.contactBody'), style: VibraType.body.copyWith(color: c.muted)),
          const SizedBox(height: 16),
          VibraTextField(key: const Key('contact-subject'), controller: _subject, hint: context.t('help.subject'), maxLength: 120),
          const SizedBox(height: 12),
          // Room to explain: a multi-line box with a character count, not a one-line field.
          VibraTextArea(key: const Key('contact-body'), controller: _body, hint: context.t('help.message'), maxLength: 4000),
          const SizedBox(height: 20),
          VibraButton(
            key: const Key('contact-send'),
            label: context.t('help.send'),
            variant: VibraButtonVariant.gradient,
            loading: _busy,
            onPressed: _busy ? null : _send,
          ),
        ],
      ),
    );
  }
}

class TicketsScreen extends ConsumerWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = DateTime.now();
    return _Shell(
      title: context.t('help.myTickets'),
      child: _loading(
        context,
        ref.watch(myTicketsProvider),
        (p) => p.items.isEmpty
            ? EmptyState(
                'notifications-none',
                key: const Key('tickets-empty'),
                textId: 'tickets-none',
                action: VibraButton(
                  key: const Key('tickets-contact'),
                  label: context.t('help.contact'),
                  variant: VibraButtonVariant.gradient,
                  expand: false,
                  onPressed: () => context.push(contactRoute),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                children: [
                  VibraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, t) in p.items.indexed) ...[
                          if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                          InkWell(
                            key: Key('ticket-${t.id}'),
                            onTap: () => context.push(ticketRoute(t.id)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(t.subject, style: VibraType.bodyStrong.copyWith(color: c.ink)),
                                        Text(
                                          '${context.t('help.status.${t.status.value}')} · ${timeAgo(L10nScope.of(context), t.updatedAt, now)}',
                                          style: VibraType.caption.copyWith(color: c.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  VIcon(VIcons.chev, size: 18, color: c.subtle),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class TicketScreen extends ConsumerStatefulWidget {
  const TicketScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends ConsumerState<TicketScreen> with UiStateMixin {
  final _reply = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty) return;
    ui.update(() => _busy = true);
    try {
      await ref.read(ticketProvider(widget.id).notifier).send(text);
      _reply.clear();
      ref.invalidate(myTicketsProvider);
    } on ApiException catch (_) {
      if (mounted) VibraToast.show(context, context.t('help.sendError'));
    } finally {
      if (mounted) ui.update(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final async = ref.watch(ticketProvider(widget.id));
    return _Shell(
      title: async.value?.subject ?? context.t('help.myTickets'),
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: VibraTextField(
                key: const Key('ticket-reply'),
                controller: _reply,
                hint: context.t('help.addMessage'),
                maxLength: 4000,
              ),
            ),
            const SizedBox(width: 8),
            VibraButton(
              key: const Key('ticket-send'),
              label: context.t('help.send'),
              small: true,
              expand: false,
              loading: _busy,
              onPressed: _busy ? null : _send,
            ),
          ],
        ),
      ),
      child: _loading(
        context,
        async,
        (t) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          children: [
            for (final m in t.messages)
              Align(
                alignment: m.fromStaff ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  key: Key('ticket-message-${m.id}'),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: const BoxConstraints(maxWidth: 300),
                  decoration: BoxDecoration(color: m.fromStaff ? c.card : c.lav2, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (m.fromStaff)
                        Text(
                          context.t('help.team'),
                          style: VibraType.caption.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                        ),
                      Text(m.body, style: VibraType.body.copyWith(color: c.ink)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
