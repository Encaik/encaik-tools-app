import 'dart:io';

import 'package:flutter/material.dart';

class CardEditor extends StatelessWidget {
  final List<String> moodOptions;
  final List<String> backgroundOptions;
  final List<String> customBackgrounds;
  final List<String> stickerOptions;
  final List<String> customStickers;
  final int selectedBackgroundIndex;
  final List<int> selectedStickerIndices;
  final String currentMood;
  final String currentLocation;
  final String currentNote;
  final DateTime currentDateTime;
  final Function(String) onMoodChanged;
  final Function(String) onLocationChanged;
  final Function(String) onNoteChanged;
  final Function(DateTime) onDateTimeChanged;
  final Function(int) onBackgroundSelected;
  final Function(int) onStickerToggled;
  final VoidCallback onGenerateCard;
  final VoidCallback onUploadBackground;
  final VoidCallback onUploadSticker;

  const CardEditor({
    super.key,
    required this.moodOptions,
    required this.backgroundOptions,
    required this.customBackgrounds,
    required this.stickerOptions,
    required this.customStickers,
    required this.selectedBackgroundIndex,
    required this.selectedStickerIndices,
    required this.currentMood,
    required this.currentLocation,
    required this.currentNote,
    required this.currentDateTime,
    required this.onMoodChanged,
    required this.onLocationChanged,
    required this.onNoteChanged,
    required this.onDateTimeChanged,
    required this.onBackgroundSelected,
    required this.onStickerToggled,
    required this.onGenerateCard,
    required this.onUploadBackground,
    required this.onUploadSticker,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
        ),
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              '编辑卡片内容',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1565C0),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 日期时间选择
          _buildSectionTitle('日期时间'),
          _buildDateTimePicker(context),
          const SizedBox(height: 16),

          // 心情选择
          _buildSectionTitle('心情'),
          _buildMoodSelector(),
          const SizedBox(height: 16),

          // 位置输入
          _buildSectionTitle('位置'),
          _buildTextField(
            hintText: '输入您的位置',
            initialValue: currentLocation,
            onChanged: onLocationChanged,
          ),
          const SizedBox(height: 16),

          // 备注输入
          _buildSectionTitle('备注'),
          _buildTextField(
            hintText: '输入备注信息',
            initialValue: currentNote,
            onChanged: onNoteChanged,
            maxLines: 3,
          ),
          const SizedBox(height: 16),

          // 背景选择
          _buildSectionTitle('背景'),
          _buildBackgroundSelector(),
          const SizedBox(height: 16),

          // 贴纸选择
          _buildSectionTitle('贴纸'),
          _buildStickerSelector(),
          const SizedBox(height: 24),

          // 生成按钮
          Center(
            child: ElevatedButton.icon(
              onPressed: onGenerateCard,
              icon: const Icon(Icons.create, color: Colors.white),
              label: const Text(
                '生成卡片',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1565C0),
        ),
      ),
    );
  }

  Widget _buildDateTimePicker(BuildContext context) {
    return InkWell(
      onTap: () async {
        final DateTime? pickedDate = await showDatePicker(
          context: context,
          initialDate: currentDateTime,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );

        if (pickedDate != null) {
          final TimeOfDay? pickedTime = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.fromDateTime(currentDateTime),
          );

          if (pickedTime != null) {
            final DateTime newDateTime = DateTime(
              pickedDate.year,
              pickedDate.month,
              pickedDate.day,
              pickedTime.hour,
              pickedTime.minute,
            );
            onDateTimeChanged(newDateTime);
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${currentDateTime.year}-${currentDateTime.month.toString().padLeft(2, '0')}-${currentDateTime.day.toString().padLeft(2, '0')} ${currentDateTime.hour.toString().padLeft(2, '0')}:${currentDateTime.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 16),
            ),
            const Icon(Icons.calendar_today, color: Color(0xFF1565C0)),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodSelector() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentMood,
          isExpanded: true,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          borderRadius: BorderRadius.circular(8),
          items: moodOptions.map((String mood) {
            return DropdownMenuItem<String>(value: mood, child: Text(mood));
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              onMoodChanged(newValue);
            }
          },
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String hintText,
    required String initialValue,
    required Function(String) onChanged,
    int maxLines = 1,
  }) {
    return TextFormField(
      initialValue: initialValue,
      onChanged: onChanged,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF1565C0)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildBackgroundSelector() {
    return Column(
      children: [
        Container(
          height: 100,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            itemCount:
                backgroundOptions.length +
                customBackgrounds.length +
                1, // +1 for upload button
            itemBuilder: (context, index) {
              // 上传按钮
              if (index ==
                  backgroundOptions.length + customBackgrounds.length) {
                return GestureDetector(
                  onTap: onUploadBackground,
                  child: Container(
                    width: 80,
                    height: 80,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey, width: 1),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate,
                      color: Color(0xFF1565C0),
                      size: 30,
                    ),
                  ),
                );
              }

              final bool isSelected = index == selectedBackgroundIndex;

              // 预设背景
              if (index < backgroundOptions.length) {
                return GestureDetector(
                  onTap: () => onBackgroundSelected(index),
                  child: Container(
                    width: 80,
                    height: 80,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF1565C0)
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Image.asset(
                        backgroundOptions[index],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              }
              // 自定义背景
              else {
                final customIndex = index - backgroundOptions.length;
                return GestureDetector(
                  onTap: () => onBackgroundSelected(index),
                  child: Container(
                    width: 80,
                    height: 80,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF1565C0)
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Image.file(
                        File(customBackgrounds[customIndex]),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              }
            },
          ),
        ),
        if (customBackgrounds.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              '自定义背景: ${customBackgrounds.length}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
      ],
    );
  }

  Widget _buildStickerSelector() {
    return Column(
      children: [
        Container(
          height: 100,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            itemCount:
                stickerOptions.length +
                customStickers.length +
                1, // +1 for upload button
            itemBuilder: (context, index) {
              // 上传按钮
              if (index == stickerOptions.length + customStickers.length) {
                return GestureDetector(
                  onTap: onUploadSticker,
                  child: Container(
                    width: 80,
                    height: 80,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey, width: 1),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate,
                      color: Color(0xFF1565C0),
                      size: 30,
                    ),
                  ),
                );
              }

              final bool isSelected = selectedStickerIndices.contains(index);

              // 预设贴纸
              if (index < stickerOptions.length) {
                return GestureDetector(
                  onTap: () => onStickerToggled(index),
                  child: Container(
                    width: 80,
                    height: 80,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF1565C0)
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Image.asset(
                        stickerOptions[index],
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              }
              // 自定义贴纸
              else {
                final customIndex = index - stickerOptions.length;
                return GestureDetector(
                  onTap: () => onStickerToggled(index),
                  child: Container(
                    width: 80,
                    height: 80,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF1565C0)
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Image.network(
                        customStickers[customIndex],
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              }
            },
          ),
        ),
        if (customStickers.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              '自定义贴纸: ${customStickers.length}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
      ],
    );
  }
}
