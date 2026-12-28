import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/common/paged_list_cubit.dart';
import 'error_state.dart';
import 'loading_shimmer.dart';

/// A screen body for a [PagedListCubit]: [header] scrolls with the cards,
/// more pages load near the end, pull down to refresh, and messages show
/// as snackbars.
class PagedListView<C extends PagedListCubit<T, F>, T, F>
    extends StatefulWidget {
  final List<Widget> Function(PagedListState<T, F> state) header;
  final Widget Function(T item) itemBuilder;
  final Widget Function(PagedListState<T, F> state) emptyBuilder;

  /// Also called on pull to refresh, e.g. to reload the stats cards.
  final VoidCallback? onRefresh;

  const PagedListView({
    super.key,
    required this.header,
    required this.itemBuilder,
    required this.emptyBuilder,
    this.onRefresh,
  });

  @override
  State<PagedListView<C, T, F>> createState() => _PagedListViewState<C, T, F>();
}

class _PagedListViewState<C extends PagedListCubit<T, F>, T, F>
    extends State<PagedListView<C, T, F>> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
        context.read<C>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<C>();
    return BlocConsumer<C, PagedListState<T, F>>(
      listenWhen: (p, c) => c.message != null && c.message != p.message,
      listener: (context, state) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(state.message!))),
      builder: (context, state) => RefreshIndicator(
        onRefresh: () {
          widget.onRefresh?.call();
          return cubit.load(silent: true);
        },
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverList.list(children: widget.header(state)),
            _content(state, cubit),
          ],
        ),
      ),
    );
  }

  Widget _content(PagedListState<T, F> state, C cubit) {
    switch (state.status) {
      case PagedListStatus.initial:
      case PagedListStatus.loading:
        return const SliverToBoxAdapter(child: ListShimmer());
      case PagedListStatus.failure:
        return SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorState(
            message: state.error ?? 'Failed to load',
            onRetry: cubit.load,
          ),
        );
      case PagedListStatus.loaded:
        break;
    }
    if (state.items.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: widget.emptyBuilder(state),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      sliver: SliverList.builder(
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) => index >= state.items.length
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            : widget.itemBuilder(state.items[index]),
      ),
    );
  }
}
