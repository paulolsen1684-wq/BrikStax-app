// lib/widgets/news_feed.dart — LEGO News on the Dashboard: a row of cards, each
// opening a reader sheet. Items come from the Worker (services/news.dart).
// Renders nothing while loading or when there is no news.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/news.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import 'atoms.dart';
import 'market.dart';

class NewsFeed extends StatefulWidget {
  const NewsFeed({super.key});
  @override State<NewsFeed> createState() => _NewsFeedState();
}

class _NewsFeedState extends State<NewsFeed> {
  List<NewsItem> _items = const [];

  @override
  void initState() {
    super.initState();
    NewsService.instance.fetch().then((items) {
      if (mounted) setState(() => _items = items);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: BrikSpace.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const MarketSectionHeader('LEGO News'),
        const SizedBox(height: BrikSpace.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          // Every card as tall as the tallest, whatever the text size.
          child: IntrinsicHeight(child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, item) in _items.indexed) ...[
                if (i > 0) const SizedBox(width: BrikSpace.md),
                _NewsCard(item),
              ],
            ],
          )),
        ),
      ]),
    );
  }
}

class _NewsCard extends StatelessWidget {
  final NewsItem item;
  const _NewsCard(this.item);

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final summary = item.summary?.trim() ?? '';
    return Semantics(button: true, child: GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => _Reader(item),
      ),
      child: Container(
        width: 250,
        clipBehavior: Clip.antiAlias,
        decoration: bt.card(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Picture(item, height: 96),
          Padding(
            padding: const EdgeInsets.all(BrikSpace.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(item.title, maxLines: 3, overflow: TextOverflow.ellipsis,
                  style: BrikType.ui(size: 15, color: bt.tx,
                      weight: FontWeight.w600)),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: BrikType.ui(size: 13, color: bt.tx2)),
              ],
              const SizedBox(height: 6),
              Text(item.timeAgo,
                  style: BrikType.ui(size: 12, color: bt.tx2)),
            ]),
          ),
        ]),
      ),
    ));
  }
}

class _Picture extends StatelessWidget {
  final NewsItem item;
  final double? height;
  const _Picture(this.item, {this.height});

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl ?? '';
    if (url.isEmpty) return const SizedBox.shrink();
    return Image.network(url, height: height, width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox.shrink());
  }
}

class _Reader extends StatelessWidget {
  final NewsItem item;
  const _Reader(this.item);

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final summary = item.summary?.trim() ?? '';
    final uri = Uri.tryParse(item.url ?? '');
    return DraggableScrollableSheet(
      expand: false, initialChildSize: .6, minChildSize: .4, maxChildSize: .9,
      builder: (_, scroll) => SafeArea(child: ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          const SheetHandle(),
          const SizedBox(height: BrikSpace.sm),
          if ((item.imageUrl ?? '').isNotEmpty) ...[
            ClipRRect(borderRadius: BorderRadius.circular(BrikRadius.control),
                child: _Picture(item)),
            const SizedBox(height: BrikSpace.lg),
          ],
          Text(item.title, style: BrikType.ui(size: 22, color: bt.tx,
              weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(item.timeAgo, style: BrikType.ui(size: 13, color: bt.tx2)),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: BrikSpace.md),
            Text(summary, style: BrikType.ui(size: 16, color: bt.tx)
                .copyWith(height: 1.45)),
          ],
          if (uri != null && uri.hasScheme) ...[
            const SizedBox(height: BrikSpace.xl),
            FilledButton(
              onPressed: () =>
                  launchUrl(uri, mode: LaunchMode.externalApplication),
              style: FilledButton.styleFrom(
                backgroundColor: bt.primary, foregroundColor: bt.onPrimary,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BrikRadius.control)),
              ),
              child: Text('Read the full story', style: BrikType.ui(size: 16,
                  color: bt.onPrimary, weight: FontWeight.w700)),
            ),
          ],
        ],
      )),
    );
  }
}
