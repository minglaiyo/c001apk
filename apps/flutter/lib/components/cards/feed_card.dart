import '../../router/link_resolver.dart';
import '../../utils/share_util.dart';
import '../../utils/html_text_util.dart';
import '../../constants/app_sizes.dart';
import '../more_panel.dart';
import 'feed_price_row.dart';
import 'package:c001apk_flutter/components/network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/cards/icon_mini_scroll_card.dart' show miniCardItem;
import '../../components/cards/vote_card.dart';
import '../../components/collapsible_height.dart';
import '../../pages/collection/collection_picker_dialog.dart';
import '../../components/html_text.dart';
import '../../components/markdown_body.dart';
import '../../components/icon_text.dart';
import '../../components/imageview.dart';
import '../../components/like_button.dart';
import '../../components/no_splash_factory.dart';
import '../feed_navigation.dart';
import '../reading_presentation.dart';
import '../content_filter_gate.dart';
import '../content_filter_text.dart';
import '../../logic/content_filter/content_filter_projection.dart';
import '../../logic/content_filter/content_filter_rule.dart';
import '../../logic/model/feed/datum.dart';
import '../../logic/model/feed/feed_price.dart';
import '../../logic/media/feed_media_context.dart';
import '../../utils/date_util.dart';
import '../../utils/extensions.dart';
import '../../utils/global_data.dart';
import '../../utils/storage_util.dart';
import '../../utils/utils.dart';
import '../../utils/markdown_content.dart';

class FeedCard extends StatelessWidget {
  const FeedCard({
    super.key,
    required this.data,
    this.isFeedContent = false,
    this.isHistory = false,
    this.onDelete,
    this.onBlock,
    this.onLike,
    this.forcePlain = false,
  });

  final Datum data;
  final bool isFeedContent;
  final bool isHistory;
  final bool forcePlain;
  final Function(dynamic id)? onDelete;
  final Function(dynamic uid)? onBlock;
  final Function(dynamic id, dynamic like)? onLike;

  void _onViewFeed(BuildContext context) {
    FeedNavigation.open(context, '${data.id}');
  }

  @override
  Widget build(BuildContext context) => ContentFilterGate(
      data: data, scope: FilterScope.feed, builder: _buildVisible);

  Widget _buildVisible(BuildContext context) {
    final compact = !isFeedContent && FeedNavigation.compactOf(context);
    return Material(
      shape:
          !isFeedContent && FeedNavigation.selectedOf(context) == '${data.id}'
              ? RoundedRectangleBorder(
                  borderRadius: const BorderRadius.all(AppRadius.card),
                  side: BorderSide(
                      color: Theme.of(context).colorScheme.primary, width: 2),
                )
              : null,
      color:
          isFeedContent ? null : Theme.of(context).colorScheme.onInverseSurface,
      borderRadius:
          isFeedContent || FeedNavigation.selectedOf(context) == '${data.id}'
              ? null
              : const BorderRadius.all(AppRadius.card),
      child: InkWell(
        highlightColor: isFeedContent ? Colors.transparent : null,
        splashColor: isFeedContent ? Colors.transparent : null,
        splashFactory: isFeedContent ? NoSplashFactory() : null,
        onTap: isFeedContent ? null : () => _onViewFeed(context),
        onLongPress: () => Get.toNamed('/copy',
            parameters: {'text': ContentFilterProjection.displayMessage(data)}),
        borderRadius: isFeedContent ? null : const BorderRadius.all(AppRadius.card),
        child: Padding(
          padding: EdgeInsets.only(bottom: isFeedContent ? 12 : 10),
          child: Column(
            mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header(
                context,
                data,
                isFeedContent,
                isHistory: isHistory,
                onDelete: onDelete,
                onBlock: () {
                  if (onBlock != null) {
                    onBlock!(data.uid);
                  }
                },
              ),
              if (compact)
                _summary(context)
              else ...[
                ..._message(context),
                _priceRow(context),
                if (hasVoteData(data)) VoteCard(data: data),
                if (!data.picArr.isNullOrEmpty) _image(),
                if (!data.forwardSourceType.isNullOrEmpty)
                  _forwardSourceFeed(context),
                if (!data.extraUrl.isNullOrEmpty) _extraUrl(context),
                if (!data.replyRows.isNullOrEmpty) _hotReply(context),
              ],
              bottomInfo(
                  context, data, isFeedContent, () => _onViewFeed(context), () {
                if (onLike != null) {
                  onLike!(data.id, data.userAction?.like);
                }
              }),
              if (!compact &&
                  (data.targetRow != null || !data.relationRows.isNullOrEmpty))
                _rows(context),
            ],
          ),
        ),
      ),
    );
  }

  /// 价格行情行：到手价/交易价与二手 listing 外链。
  /// 数据缺失时整体不绘制（见 FeedPriceRow）。
  Widget _priceRow(BuildContext context) {
    final price = data.priceDisplayOf;
    final link = data.tradeLinkOf;
    if (price == null && link == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: FeedPriceRow(
        price: price,
        link: link,
        onOpenLink: (url) => openLink(url),
      ),
    );
  }

  Widget _summary(BuildContext context) {
    final pictures = data.picArr ?? <String>[];
    final media = mediaGalleryArguments(pictures,
        mediaItems: mediaForDatum(data),
        contentId: data.id?.toString())['mediaItems'] as List<FeedMedia>;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _priceRow(context),
        if (!data.messageTitle.isNullOrEmpty)
          Text(parseHtmlString(data.messageTitle!),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        if (hasVoteData(data)) VoteCard(data: data),
        ContentFilterText(
            key: ValueKey('feed-summary:${data.id}'),
            source: data.message ?? '',
            builder: (message) => Text(
                parseHtmlString(MarkdownContent.parse(message).preview),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, height: 1.5))),
        if (pictures.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
                height: 72,
                child: Row(children: [
                  for (var i = 0; i < pictures.length && i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                        child: GestureDetector(
                      onTap: () => Get.toNamed('/imageview',
                          arguments: mediaGalleryArguments(pictures,
                              mediaItems: media,
                              contentId: data.id?.toString(),
                              initialPage: i)),
                      child: ClipRRect(
                          borderRadius: const BorderRadius.all(AppRadius.small),
                          child: mediaThumbnail(media[i],
                              width: double.infinity,
                              height: 72,
                              fit: BoxFit.cover)),
                    )),
                  ],
                ])),
          ),
      ]),
    );
  }

  Widget _image() {
    return Padding(
      padding: EdgeInsets.only(
        left: isFeedContent ? 16 : 10,
        top: 10,
        right: isFeedContent ? 16 : 10,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          double maxWidth = constraints.maxWidth;
          return image(
            maxWidth,
            data.picArr!,
            mediaItems: mediaForDatum(data),
            contentId: data.id?.toString(),
          );
        },
      ),
    );
  }

  Widget _forwardSourceFeed(BuildContext context) {
    final source = data.forwardSourceFeed;
    if (source == null) return _forwardSourceVisible(context);
    return ContentFilterGate(
        data: source, scope: FilterScope.feed, builder: _forwardSourceVisible);
  }

  Widget _forwardSourceVisible(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: isFeedContent ? 16 : 10,
        top: 10,
        right: isFeedContent ? 16 : 10,
      ),
      child: Material(
        color: isFeedContent
            ? Theme.of(context).colorScheme.onInverseSurface
            : Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.all(AppRadius.card),
        child: InkWell(
          onTap: data.forwardSourceFeed != null
              ? () =>
                  FeedNavigation.open(context, '${data.forwardSourceFeed?.id}')
              : null,
          onLongPress: data.forwardSourceFeed != null
              ? () => Get.toNamed('/copy', parameters: {
                    'text': ContentFilterProjection.displayMessage(
                        data.forwardSourceFeed!)
                  })
              : null,
          borderRadius: const BorderRadius.all(AppRadius.card),
          child: Padding(
            padding: AppSpacing.pageInsets,
            child: data.forwardSourceFeed == null
                ? Text(
                    '动态已被删除',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!data
                          .forwardSourceFeed!.messageTitle.isNullOrEmpty) ...[
                        htmlText(
                            '<a class="feed-link-uname" href="/u/${data.forwardSourceFeed?.uid}">@${data.forwardSourceFeed?.username}</a>: ${data.forwardSourceFeed?.messageTitle}',
                            picArr: data.forwardSourceFeed!.picArr,
                            mediaItems: mediaForDatum(data.forwardSourceFeed!),
                            contentId: data.forwardSourceFeed!.id?.toString()),
                        ContentFilterText(
                            source: data.forwardSourceFeed!.message ?? '',
                            builder: (message) => FeedText(message,
                                preview: true,
                                picArr: data.forwardSourceFeed!.picArr,
                                mediaItems:
                                    mediaForDatum(data.forwardSourceFeed!),
                                contentId:
                                    data.forwardSourceFeed!.id?.toString())),
                      ],
                      if (data.forwardSourceFeed!.messageTitle.isNullOrEmpty)
                        ContentFilterText(
                            source: data.forwardSourceFeed!.message ?? '',
                            builder: (message) => FeedText(
                                '<a class="feed-link-uname" href="/u/${data.forwardSourceFeed?.uid}">@${data.forwardSourceFeed?.username}</a>:\n$message',
                                preview: true,
                                picArr: data.forwardSourceFeed!.picArr,
                                mediaItems:
                                    mediaForDatum(data.forwardSourceFeed!),
                                contentId:
                                    data.forwardSourceFeed!.id?.toString())),
                      if (!data.forwardSourceFeed!.picArr.isNullOrEmpty) ...[
                        const SizedBox(height: 10),
                        LayoutBuilder(
                          builder: (context, constraints) => image(
                              constraints.maxWidth,
                              data.forwardSourceFeed!.picArr!,
                              mediaItems:
                                  mediaForDatum(data.forwardSourceFeed!),
                              contentId:
                                  data.forwardSourceFeed!.id?.toString()),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _extraUrl(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: isFeedContent ? 16 : 10,
        top: 10,
        right: isFeedContent ? 16 : 10,
      ),
      child: Material(
        color: isFeedContent
            ? Theme.of(context).colorScheme.onInverseSurface
            : Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.all(AppRadius.card),
        child: InkWell(
          onTap: () => openLink(
              data.extraUrl!, data.extraTitle ?? '', true, context),
          borderRadius: const BorderRadius.all(AppRadius.card),
          child: Padding(
            padding: AppSpacing.pageInsets,
            child: Row(
              children: [
                !data.extraPic.isNullOrEmpty
                    ? clipNetworkImage(
                        data.extraPic!,
                        radius: 8,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.all(AppRadius.small),
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        child: Icon(
                          Icons.link_rounded,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.extraTitle.toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        data.extraUrl.toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.outline),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hotReply(BuildContext context) {
    return ContentFilterGate(
        data: data.replyRows!.first,
        scope: FilterScope.comment,
        builder: _hotReplyVisible);
  }

  Widget _hotReplyVisible(BuildContext context) {
    var reply = data.replyRows![0];
    var replyPic = reply.picArr.isNullOrEmpty
        ? ''
        : ''' <a class="feed-forward-pic" href=${reply.pic}>查看图片(${reply.picArr!.length})</a>''';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(left: 10, top: 10, right: 10),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.all(AppRadius.card),
        child: InkWell(
          onTap: () => _onViewFeed(context),
          onLongPress: () => Get.toNamed('/copy', parameters: {
            'text': ContentFilterProjection.displayMessage(reply)
          }),
          borderRadius: const BorderRadius.all(AppRadius.card),
          child: Padding(
            padding: AppSpacing.pageInsets,
            child: ContentFilterText(
                source: reply.message ?? '',
                builder: (message) => htmlText(
                      """<a class="feed-link-uname" href="/u/${reply.uid}">${reply.userInfo?.username}</a>: $message$replyPic""",
                      fontSize: 14,
                      onShowTotalReply: _onViewFeed,
                      picArr: reply.picArr,
                      mediaItems:
                          mediaForDatum(reply, type: MediaContentType.reply),
                      contentId: reply.id?.toString(),
                      contentType: MediaContentType.reply,
                    )),
          ),
        ),
      ),
    );
  }

  Widget _rows(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: isFeedContent ? 16 : 10,
        top: 10,
        right: isFeedContent ? 16 : 10,
      ),
      child: Wrap(
        spacing: 5.0,
        runSpacing: 5.0,
        children: [
          if (data.targetRow != null)
            miniCardItem(
              context,
              data.targetRow!.logo!.orEmpty,
              data.targetRow!.title.orEmpty,
              data.targetRow!.url.orEmpty,
              isFeedContent ? false : true,
              false,
            ),
          if (!data.relationRows.isNullOrEmpty)
            ...data.relationRows!.map(
              (item) => miniCardItem(
                context,
                item.logo.orEmpty,
                item.title.orEmpty,
                item.url.orEmpty,
                isFeedContent ? false : true,
                false,
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _message(BuildContext context) {
    final reading = isFeedContent && ReadingPresentation.of(context);
    return [
      if (!data.messageTitle.isNullOrEmpty)
        Padding(
          padding: EdgeInsets.only(
            left: isFeedContent ? 16 : 10,
            top: 5,
            right: isFeedContent ? 16 : 10,
          ),
          child: htmlText(
            data.messageTitle.orEmpty,
            fontSize: reading ? 28 : 16,
            isBold: true,
            picArr: data.picArr,
            mediaItems: mediaForDatum(data),
            contentId: data.id?.toString(),
          ),
        ),
      Padding(
        padding: EdgeInsets.only(
          left: isFeedContent ? 16 : 10,
          top: 5,
          right: isFeedContent ? 16 : 10,
        ),
        child: ContentFilterText(
          key: ValueKey('feed-message:${data.id}'),
          source: data.message.orEmpty,
          builder: (message) {
            if (isFeedContent) {
              return FeedText(
                message,
                fontSize: reading ? 18 : 16,
                lineHeight: reading ? 1.7 : 1.5,
                forcePlain: forcePlain,
                picArr: data.picArr,
                mediaItems: mediaForDatum(data),
                contentId: data.id?.toString(),
              );
            }
            if (GStorage.foldLongFeeds) {
              return _foldWhenLong(
                context,
                FeedText(
                  message,
                  fontSize: 16,
                  lineHeight: 1.5,
                  forcePlain: forcePlain,
                  picArr: data.picArr,
                  mediaItems: mediaForDatum(data),
                  contentId: data.id?.toString(),
                ),
              );
            }
            return FeedText(
              message,
              fontSize: 16,
              lineHeight: 1.5,
              preview: true,
              previewMaxLines: 5,
              onPreviewMore: () =>
                  FeedNavigation.open(context, '${data.id ?? data.entityId ?? ''}'),
              forcePlain: forcePlain,
              picArr: data.picArr,
              mediaItems: mediaForDatum(data),
              contentId: data.id?.toString(),
            );
          },
        ),
      )
    ];
  }

  /// List cards can clamp long bodies to about eight lines (#46).
  Widget _foldWhenLong(BuildContext context, Widget child) {
    if (isFeedContent || !GStorage.foldLongFeeds) return child;
    return CollapsibleHeight(
      key: ValueKey('feed-fold:${data.id}'),
      maxHeight: MediaQuery.textScalerOf(context).scale(16) * 1.5 * 8,
      child: child,
    );
  }
}

Widget header(
  BuildContext context,
  Datum data,
  bool isFeedContent, {
  bool isHeader = false,
  bool isHistory = false,
  Function(dynamic id)? onDelete,
  Function()? onBlock,
}) {
  return Row(
    children: [
      Flexible(
        flex: 1,
        child: Padding(
          padding: EdgeInsets.only(
            left: isHeader
                ? 0
                : isFeedContent
                    ? 16
                    : 10,
            top: isHeader
                ? 0
                : isFeedContent
                    ? 12
                    : 10,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () => Get.toNamed('/u/${data.uid}'),
                child: clipNetworkImage(
                  data.userAvatar.orEmpty,
                  radius: 50,
                  width: 35,
                  height: 35,
                  isAvatar: true,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.userInfo?.username ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (isFeedContent || !data.infoHtml.isNullOrEmpty) ...[
                          Text(
                            isFeedContent
                                ? DateUtil.fromToday(data.dateline)
                                : parseHtmlString(data.infoHtml.orEmpty),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        if (!data.deviceTitle.isNullOrEmpty)
                          Flexible(
                            flex: 1,
                            child: IconText(
                              icon: Icons.smartphone,
                              text: parseHtmlString(
                                  data.deviceTitle.orEmpty),
                            ),
                          ),
                      ],
                    )
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      if (!isFeedContent && data.isStickTop == 1)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.all(Radius.circular(4)),
            border: Border.all(
              width: 1.25,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: Text(
            '置顶',
            style: TextStyle(
              height: 1,
              fontSize: 12,
              color: Theme.of(context).colorScheme.primary,
            ),
            strutStyle: const StrutStyle(
              leading: 0,
              height: 1,
              fontSize: 12,
            ),
          ),
        ),
      if (!isFeedContent)
        IconButton(
          onPressed: () => showMorePanel(
            context: context,
            actions: [
              MorePanelAction(
                icon: Icons.copy_outlined,
                label: '复制',
                onSelected: () =>
                    Utils.copyText('https://www.coolapk.com/feed/${data.id}'),
              ),
              MorePanelAction(
                icon: Icons.block,
                label: '屏蔽',
                onSelected: () {
                  GStorage.onBlock(data.uid);
                  onBlock?.call();
                },
              ),
              if (!isHistory)
                MorePanelAction(
                  icon: Icons.star_border,
                  label: '收藏到收藏单…',
                  onSelected: () =>
                      showCollectionPickerDialog(context, data.id),
                ),
              MorePanelAction(
                  icon: Icons.error_outline,
                  label: '举报',
                  onSelected: () => report(data.id, ReportType.Feed),
                ),
              if (isHistory || data.uid.toString() == GlobalData().uid)
                MorePanelAction(
                  icon: Icons.delete_outline,
                  label: '删除',
                  onSelected: () => onDelete?.call(data.id),
                ),
            ],
          ),
          icon: const Icon(Icons.keyboard_arrow_down),
          color: Theme.of(context).colorScheme.outline,
        ),
    ],
  );
}

Widget bottomInfo(
  BuildContext context,
  Datum data,
  bool isFeedContent,
  Function()? onViewFeed,
  Function()? onLike, {
  bool isFeedArticle = false,
}) {
  return Padding(
    padding: EdgeInsets.only(
      left: isFeedContent ? 16 : 10,
      top: isFeedArticle ? 0 : 10,
      right: isFeedContent ? 16 : 10,
    ),
    child: Row(
      children: [
        Expanded(
          flex: 1,
          child: Row(children: [
            if (data.isSelfOnly) ...[
              const SelfOnlyBadge(),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                isFeedContent
                    ? !data.ipLocation.isNullOrEmpty
                        ? '发布于 ${data.ipLocation}'
                        : ''
                    : DateUtil.fromToday(data.dateline),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
              ),
            ),
          ]),
        ),
        if (data.replynum != null)
          LikeButton(
            value: data.replynum,
            icon: Icons.message_outlined,
            // onClick: () {
            //   // todo
            //   SmartDialog.showToast('${data.replynum}');
            // },
          ),
        if (data.likenum != null)
          LikeButton(
            value: data.likenum,
            icon: data.userAction?.like == 1
                ? Icons.thumb_up
                : Icons.thumb_up_alt_outlined,
            isLike: data.userAction?.like == 1,
            onClick: () {
              if (GlobalData().isLogin && onLike != null) {
                onLike();
              }
            },
          ),
      ],
    ),
  );
}

