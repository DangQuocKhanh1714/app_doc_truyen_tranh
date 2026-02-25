import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/manga_model.dart';
import '../../data/services/database_helper.dart'; // Đảm bảo có fetchCategories()
import '../widgets/custom_app_bar.dart';
import 'manga_detail_screen.dart';

// Bloc Imports
import '../../logic/category_bloc/category_bloc.dart';
import '../../logic/category_bloc/category_event.dart';
import '../../logic/category_bloc/category_state.dart';

class CategoryResultScreen extends StatefulWidget {
  final String categoryName;

  const CategoryResultScreen({super.key, required this.categoryName});

  @override
  State<CategoryResultScreen> createState() => _CategoryResultScreenState();
}

class _CategoryResultScreenState extends State<CategoryResultScreen> {
  final TextEditingController _searchController = TextEditingController();
  late String _currentCategory; // Dùng biến này để cập nhật tiêu đề khi đổi thể loại

  @override
  void initState() {
    super.initState();
    _currentCategory = widget.categoryName;
    _loadData();
  }

  void _loadData() {
    context.read<CategoryBloc>().add(FetchMangasByCategory(_currentCategory));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // TÍNH NĂNG MENU NHANH TÍCH HỢP TỪ HOME SCREEN
  void _showCategoryBottomSheet(BuildContext context) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Đổi thể loại nhanh",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              const Divider(),
              Flexible(
                child: FutureBuilder<List<String>>(
                  future: DatabaseHelper().fetchCategories(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text("Không có thể loại nào"),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        final category = snapshot.data![index];
                        return ListTile(
                          selected: category == _currentCategory,
                          selectedColor: Colors.redAccent,
                          title: Text(
                            category,
                            style: TextStyle(
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(context); // Đóng menu
                            setState(() {
                              _currentCategory = category; // Cập nhật tên thể loại hiện tại
                            });
                            // Gọi Bloc để tải dữ liệu của thể loại mới
                            context.read<CategoryBloc>().add(FetchMangasByCategory(category));
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // Header với CustomAppBar
          CustomAppBar(
            searchController: _searchController,
            onSearchChanged: (value) {
              context.read<CategoryBloc>().add(
                FetchMangasByCategory(_currentCategory, query: value),
              );
            },
            // Gán chức năng hiện menu nhanh vào đây
            onCategoryTap: () => _showCategoryBottomSheet(context),
          ),

          // Hiển thị tiêu đề thể loại hiện tại
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios, size: 18),
                  onPressed: () => Navigator.pop(context),
                ),
                Text(
                  "Thể loại: $_currentCategory",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          Expanded(
            child: BlocBuilder<CategoryBloc, CategoryState>(
              builder: (context, state) {
                if (state is CategoryLoading) {
                  return const Center(child: CircularProgressIndicator(color: Colors.redAccent));
                }

                if (state is CategoryLoaded) {
                  final mangas = state.mangas;
                  if (mangas.isEmpty) {
                    return const Center(child: Text("Không tìm thấy truyện nào"));
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 0.55, // Giảm nhẹ thông số này (từ 0.6 xuống 0.55) để khung hình dài hơn một chút
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 20, // Tăng khoảng cách giữa các hàng cho đỡ rối
                    ),
                    itemCount: mangas.length,
                    itemBuilder: (context, index) => _buildMangaItem(context, mangas[index], theme),
                  );
                }
                
                if (state is CategoryError) {
                  return Center(child: Text(state.message));
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMangaItem(BuildContext context, MangaModel manga, ThemeData theme) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => MangaDetailScreen(manga: manga)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Phần ảnh bìa (Sử dụng Expanded để chiếm không gian linh hoạt trong Grid)
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  manga.imageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (context, error, stackTrace) => 
                    Container(color: theme.cardColor, child: const Icon(Icons.broken_image)),
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 8),

          // 2. PHẦN QUAN TRỌNG: Cố định chiều cao cho tên truyện
          SizedBox(
            height: 38, // Chiều cao tương đương 2 dòng chữ (tùy chỉnh theo fontSize)
            child: Text(
              manga.title,
              maxLines: 2, 
              overflow: TextOverflow.ellipsis, // Hiện dấu "..." nếu quá dài
              style: TextStyle(
                fontSize: 13, // Giảm nhẹ size để trông thanh thoát hơn
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyLarge?.color,
                height: 1.2, // Khoảng cách dòng
              ),
            ),
          ),
        ],
      ),
    );
  }
}