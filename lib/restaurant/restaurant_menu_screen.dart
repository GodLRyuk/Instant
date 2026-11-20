import 'package:flutter/material.dart';
import 'restaurant_cart.dart';
import '../models/restaurant_models.dart';
import '../widgets/restaurant_widgets.dart';

/// Screen 3: one restaurant with its dishes.
class RestaurantMenuScreen extends StatefulWidget {
  const RestaurantMenuScreen({
    super.key,
    required this.restaurant,
    required this.items,
    required this.cart,
    required this.onViewCart,
  });

  final Restaurant restaurant;
  final List<MenuItem> items;
  final RestaurantCart cart;
  final VoidCallback onViewCart;

  @override
  State<RestaurantMenuScreen> createState() => _RestaurantMenuScreenState();
}

class _RestaurantMenuScreenState extends State<RestaurantMenuScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _searchQuery = '';

  Restaurant get _r => widget.restaurant;

  Map<String, List<MenuItem>> get _menuByCategory {
    final groups = <String, List<MenuItem>>{};
    for (final item in widget.items) {
      final category = item.category.trim().isEmpty
          ? 'Other'
          : item.category.trim();
      groups.putIfAbsent(category, () => <MenuItem>[]).add(item);
    }
    return groups;
  }

  List<String> get _categories => ['All', ..._menuByCategory.keys];

  Map<String, List<MenuItem>> get _visibleMenuByCategory {
    final groups = _menuByCategory;
    final query = _searchQuery.trim().toLowerCase();
    return {
      for (final entry in groups.entries)
        if (_selectedCategory == 'All' || entry.key == _selectedCategory)
          if (entry.value.any((item) => _matchesSearch(item, query)))
            entry.key: entry.value
                .where((item) => _matchesSearch(item, query))
                .toList(),
    };
  }

  bool _matchesSearch(MenuItem item, String query) {
    if (query.isEmpty) return true;
    return item.name.toLowerCase().contains(query) ||
        item.description.toLowerCase().contains(query) ||
        item.category.toLowerCase().contains(query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _add(MenuItem item) async {
    if (!_r.isOpen || !item.isAvailable) return;
    final hasAddons = item.addonGroups.isNotEmpty;
    final addons = !hasAddons
        ? const <MenuAddonOption>[]
        : await _chooseAddons(item);
    if (!mounted || addons == null) return;
    final cart = widget.cart;
    if (!cart.isEmpty && cart.restaurant?.id != _r.id) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Start a new cart?'),
          content: Text(
            'Your cart has items from ${cart.restaurant!.name}. '
            'Adding this dish will clear it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Start new cart'),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    }
    cart.add(_r, item, addons: addons);
    if (hasAddons) widget.onViewCart();
  }

  Future<List<MenuAddonOption>?> _chooseAddons(MenuItem item) {
    const accent = Color(0xFFB84411);
    const surface = Color(0xFFFFFBF5);
    final selected = <MenuAddonOption>{};
    int countSelected(MenuAddonGroup group) =>
        group.options.where(selected.contains).length;

    return showModalBottomSheet<List<MenuAddonOption>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final canContinue = item.addonGroups.every(
            (group) => countSelected(group) >= group.minSelections,
          );
          final total = selected.fold<double>(
            item.price,
            (sum, option) => sum + option.price,
          );
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.75,
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: RColors.darkGreen,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          rupees(item.price),
                          style: const TextStyle(
                            color: RColors.darkGreen,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final group in item.addonGroups) ...[
                              const Divider(
                                color: Color(0xFFEDE3D8),
                                height: 20,
                              ),
                              Text(
                                group.name,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              if (group.minSelections > 0)
                                Text(
                                  group.minSelections == group.maxSelections
                                      ? 'Select ${group.minSelections}'
                                      : 'Select at least ${group.minSelections}',
                                )
                              else if (group.maxSelections != null)
                                Text(
                                  'Optional · Select up to ${group.maxSelections}',
                                ),
                              for (final option in group.options)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: CheckboxListTile(
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    activeColor: accent,
                                    contentPadding: const EdgeInsets.only(
                                      right: 14,
                                    ),
                                    title: Text(option.name),
                                    secondary: Text(
                                      '+${rupees(option.price)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: selected.contains(option)
                                            ? const Color(0xFFE6AC93)
                                            : const Color(0xFFEDE3D8),
                                      ),
                                    ),
                                    tileColor: Colors.white,
                                    selectedTileColor: const Color(0xFFFFEFE5),
                                    selected: selected.contains(option),
                                    value: selected.contains(option),
                                    onChanged:
                                        selected.contains(option) ||
                                            group.maxSelections == null ||
                                            group.maxSelections == 1 ||
                                            countSelected(group) <
                                                group.maxSelections!
                                        ? (checked) => setState(() {
                                            if (checked != true) {
                                              selected.remove(option);
                                              return;
                                            }
                                            if (group.maxSelections == 1) {
                                              selected.removeAll(group.options);
                                            }
                                            selected.add(option);
                                          })
                                        : null,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: canContinue
                          ? () => Navigator.pop(context, selected.toList())
                          : null,
                      child: Row(
                        children: [
                          const Expanded(child: Text('Add to cart')),
                          const SizedBox(width: 12),
                          Text(rupees(total)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: RColors.bg,
      bottomNavigationBar: _buildCartBar(),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Hero
          SizedBox(
            height: 170,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FoodImage(
                  url: _r.imageUrl,
                  label: _r.cuisines.isEmpty ? '' : _r.cuisines.first,
                ),
                Positioned(
                  top: topPad + 10,
                  left: 16,
                  child: RoundIconButton(
                    icon: Icons.arrow_back,
                    label: 'Back',
                    onTap: () => Navigator.maybePop(context),
                  ),
                ),
              ],
            ),
          ),
          // Everything below overlaps the hero by 34 px
          Transform.translate(
            offset: const Offset(0, -34),
            child: Column(
              children: [
                _buildInfoCard(),
                _buildCategoryChips(),
                _buildSearchField(),
                _buildMenuSections(),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _r.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            _r.cuisineText,
            style: const TextStyle(fontSize: 13, color: RColors.muted),
          ),
          const SizedBox(height: 6),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              if (_r.rating > 0) RatingPill(_r.rating),
              if (_r.ratingCount > 0)
                Text(
                  '${_r.ratingCount} ratings',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF444444),
                  ),
                ),
              Text(
                '${_r.etaText} · ${_r.distanceKm.toStringAsFixed(1)} km',
                style: const TextStyle(fontSize: 13, color: Color(0xFF444444)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _r.statusText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _r.isOpen ? RColors.green : RColors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSections() {
    final groups = _visibleMenuByCategory.entries.toList();
    if (groups.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _searchQuery.trim().isEmpty
              ? 'No dishes are available in this category.'
              : 'No food found for “${_searchQuery.trim()}”.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final group in groups) ...[
            Container(
              margin: const EdgeInsets.only(top: 14, bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5E9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFD7EAD5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      color: RColors.darkGreen,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      group.key,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: RColors.darkGreen,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${group.value.length} ${group.value.length == 1 ? 'item' : 'items'}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: RColors.darkGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (final item in group.value)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _DishCard(
                  item: item,
                  qty: widget.cart.restaurant?.id == _r.id
                      ? widget.cart.plainLine(item.id)?.qty ?? 0
                      : 0,
                  enabled: _r.isOpen && item.isAvailable,
                  cart: widget.cart,
                  onAdd: () => _add(item),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (final category in _categories)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: PillChip(
                  label: category,
                  selected: _selectedCategory == category,
                  onTap: () => setState(() => _selectedCategory = category),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'Search food or dishes',
          hintStyle: const TextStyle(color: RColors.muted, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: RColors.green),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE3E8E3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: RColors.green, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildCartBar() {
    return ListenableBuilder(
      listenable: widget.cart,
      builder: (context, _) {
        final cart = widget.cart;
        final inThis = !cart.isEmpty && cart.restaurant?.id == _r.id;
        if (!inThis) return const SizedBox.shrink();
        final n = cart.itemCount;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Material(
              color: RColors.green,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: widget.onViewCart,
                child: SizedBox(
                  height: 60,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$n ${n == 1 ? 'item' : 'items'} · ${rupees(cart.itemSubtotal)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'View cart →',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DishCard extends StatelessWidget {
  const _DishCard({
    required this.item,
    required this.qty,
    required this.enabled,
    required this.cart,
    required this.onAdd,
  });

  final MenuItem item;
  final int qty;
  final bool enabled;
  final RestaurantCart cart;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: item.isAvailable ? 1 : 0.55,
      child: Material(
        color: Colors.white,
        elevation: 2,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VegMark(isVeg: item.isVeg),
                    const SizedBox(height: 4),
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          rupees(item.price),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (item.discountPercent != null) ...[
                          Text(
                            rupees(item.mrp!),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF777777),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          Text(
                            '${item.discountPercent}% OFF',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: RColors.red,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: RColors.muted,
                        ),
                      ),
                    ],
                    if (!item.isAvailable)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'Currently unavailable',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: RColors.red,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: FoodImage(
                          url: item.imageUrl,
                          label: '',
                          color: const Color(0xFFC9722A),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 6,
                      child: Center(
                        child: qty == 0 || item.addonGroups.isNotEmpty
                            ? Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                elevation: 1,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: enabled ? onAdd : null,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                      vertical: 7,
                                    ),
                                    child: Text(
                                      'ADD',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: enabled
                                            ? RColors.green
                                            : Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : QtyStepper(
                                qty: qty,
                                onMinus: () {
                                  final line = cart.plainLine(item.id);
                                  if (line != null) cart.decrement(line);
                                },
                                onPlus: onAdd,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
