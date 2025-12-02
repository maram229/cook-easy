import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:recipes_ui/core/enums/screen_size.dart';
import 'package:recipes_ui/features/recipes/recipes_data.dart';
import 'package:recipes_ui/features/recipes/recipes_layout.dart';
import 'package:recipes_ui/features/recipes/views/pages/add_recipes_pages.dart';
import 'package:recipes_ui/features/recipes/views/pages/login.dart';
import 'package:recipes_ui/features/recipes/views/pages/recipe_page.dart';
import 'package:recipes_ui/features/recipes/views/widgets/recipe_list_item.dart';
import 'package:recipes_ui/features/recipes/views/widgets/recipe_list_item_wrapper.dart';
import 'package:recipes_ui/services/authservices.dart';
import 'package:recipes_ui/features/recipes/models/recipe.dart';

class RecipesPage extends StatefulWidget {
  const RecipesPage({Key? key}) : super(key: key);

  @override
  State<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends State<RecipesPage> with SingleTickerProviderStateMixin {
  final ValueNotifier<ScrollDirection> scrollDirectionNotifier =
      ValueNotifier<ScrollDirection>(ScrollDirection.forward);

  final Set<int> _favoriteRecipeIds = {};
  String _searchQuery = '';
  String? _filterCountry;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  Future<void> _handleRecipeTap(Recipe recipe) async {
    String? user = await AuthServices.getLoggedInUser();
    if (!mounted) return;

    if (user == null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Connexion requise"),
          content: const Text(
              "Vous devez créer un compte ou vous connecter pour voir les détails de la recette."),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
              },
              child: const Text("Se connecter / S'inscrire"),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Annuler"),
            ),
          ],
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => RecipePage(recipe)),
      );
    }
  }

  void _toggleFavorite(int recipeId) {
    setState(() {
      if (_favoriteRecipeIds.contains(recipeId)) {
        _favoriteRecipeIds.remove(recipeId);
      } else {
        _favoriteRecipeIds.add(recipeId);
      }
    });
  }

  Future<void> _logout() async {
    await AuthServices.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _openAddRecipe() async {
    final newRecipe = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(builder: (_) => const AddRecipePage()),
    );

    if (newRecipe != null) {
      setState(() {
        RecipesData.dessertMenu.add(newRecipe);
      });
    }
  }

  List<Recipe> _getFilteredRecipes({bool favoritesOnly = false}) {
    List<Recipe> recipes = favoritesOnly
        ? RecipesData.dessertMenu
            .where((r) => _favoriteRecipeIds.contains(r.id))
            .toList()
        : List<Recipe>.from(RecipesData.dessertMenu);

    if (_searchQuery.isNotEmpty) {
      recipes = recipes
          .where((r) => r.title.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    if (_filterCountry != null && _filterCountry!.isNotEmpty) {
      recipes = recipes
          .where((r) => r.description.toLowerCase().contains(_filterCountry!.toLowerCase()))
          .toList();
    }

    return recipes;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Recettes"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.menu_book), text: "Toutes les recettes"),
            Tab(icon: Icon(Icons.favorite), text: "Favoris"),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Se déconnecter',
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Rechercher une recette...',
                      prefixIcon: Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white70,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => setState(() {
                      _searchQuery = value;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Filtrer par pays...',
                      prefixIcon: Icon(Icons.flag),
                      filled: true,
                      fillColor: Colors.white70,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => setState(() {
                      _filterCountry = value;
                    }),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildRecipeGrid(favoritesOnly: false),
                _buildRecipeGrid(favoritesOnly: true),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddRecipe,
        tooltip: "Ajouter une recette",
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildRecipeGrid({required bool favoritesOnly}) {
    final recipes = _getFilteredRecipes(favoritesOnly: favoritesOnly);

    if (recipes.isEmpty) {
      return const Center(
        child: Text("Aucune recette trouvée"),
      );
    }

    return NotificationListener<UserScrollNotification>(
      onNotification: (UserScrollNotification notification) {
        if (notification.direction == ScrollDirection.forward ||
            notification.direction == ScrollDirection.reverse) {
          scrollDirectionNotifier.value = notification.direction;
        }
        return true;
      },
      child: GridView.builder(
        padding: EdgeInsets.only(
          left: ScreenSize.of(context).isLarge ? 10 : 5,
          right: ScreenSize.of(context).isLarge ? 10 : 5,
          top: 10,
          bottom: MediaQuery.of(context).padding.bottom + 20,
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: RecipesLayout.of(context).gridCrossAxisCount,
          childAspectRatio: RecipesLayout.of(context).gridChildAspectRatio,
        ),
        itemCount: recipes.length,
        itemBuilder: (context, i) {
          final recipe = recipes[i];
          final isFavorite = _favoriteRecipeIds.contains(recipe.id);

          return ValueListenableBuilder(
            valueListenable: scrollDirectionNotifier,
            child: GestureDetector(
              onTap: () => _handleRecipeTap(recipe),
              child: Stack(
                children: [
                  RecipeListItem(recipe),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => _toggleFavorite(recipe.id),
                      child: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? Colors.red : Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            builder: (context, ScrollDirection scrollDirection, child) {
              return RecipeListItemWrapper(
                scrollDirection: scrollDirection,
                child: child!,
              );
            },
          );
        },
      ),
    );
  }
}
