import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorkspaceTab {
  final String id;
  final String title;
  final IconData icon;
  final Widget widget;
  final bool isClosable;
  final String? route;
  final Map<String, dynamic>? arguments;

  WorkspaceTab({
    required this.id,
    required this.title,
    this.icon = Icons.tab,
    required this.widget,
    this.isClosable = true,
    this.route,
    this.arguments,
  });
}

class TabWorkspaceState {
  final List<WorkspaceTab> tabs;
  final int activeIndex;

  TabWorkspaceState({
    required this.tabs,
    required this.activeIndex,
  });

  WorkspaceTab? get activeTab =>
      tabs.isNotEmpty && activeIndex >= 0 && activeIndex < tabs.length
          ? tabs[activeIndex]
          : null;

  TabWorkspaceState copyWith({
    List<WorkspaceTab>? tabs,
    int? activeIndex,
  }) {
    return TabWorkspaceState(
      tabs: tabs ?? this.tabs,
      activeIndex: activeIndex ?? this.activeIndex,
    );
  }
}

class TabWorkspaceNotifier extends StateNotifier<TabWorkspaceState> {
  TabWorkspaceNotifier()
      : super(
          TabWorkspaceState(
            tabs: [],
            activeIndex: 0,
          ),
        );

  void openTab(WorkspaceTab tab) {
    // Check if a tab with this ID is already open
    final existingIndex = state.tabs.indexWhere((t) => t.id == tab.id);

    if (existingIndex != -1) {
      // Page opens once per tab: simply switch to existing tab
      state = state.copyWith(activeIndex: existingIndex);
    } else {
      // Add new tab and focus it
      final newTabs = List<WorkspaceTab>.from(state.tabs)..add(tab);
      state = state.copyWith(
        tabs: newTabs,
        activeIndex: newTabs.length - 1,
      );
    }
  }

  void switchTab(int index) {
    if (index >= 0 && index < state.tabs.length) {
      state = state.copyWith(activeIndex: index);
    }
  }

  void closeTab(String id) {
    final index = state.tabs.indexWhere((t) => t.id == id);
    if (index == -1) return;

    if (!state.tabs[index].isClosable) return;

    final newTabs = List<WorkspaceTab>.from(state.tabs)..removeAt(index);
    int newActive = state.activeIndex;

    if (newTabs.isEmpty) {
      newActive = 0;
    } else if (index <= state.activeIndex) {
      newActive = (state.activeIndex - 1).clamp(0, newTabs.length - 1);
    }

    state = state.copyWith(tabs: newTabs, activeIndex: newActive);
  }

  void closeOtherTabs(String id) {
    final target = state.tabs.firstWhere((t) => t.id == id);
    final preserved = state.tabs.where((t) => !t.isClosable || t.id == id).toList();
    final newActive = preserved.indexOf(target);
    state = state.copyWith(tabs: preserved, activeIndex: newActive != -1 ? newActive : 0);
  }
}

final tabWorkspaceProvider =
    StateNotifierProvider<TabWorkspaceNotifier, TabWorkspaceState>((ref) {
  return TabWorkspaceNotifier();
});
