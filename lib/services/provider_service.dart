import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/features/contacts/services/contact_history_service.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_database.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/view_models/connection_view_model.dart';
import 'package:neo_messaging_app/view_models/home_viewmodel.dart';
import 'package:neo_messaging_app/view_models/keyboard_theme_viewmodel.dart';
import 'package:neo_messaging_app/view_models/keyboard_viewmodel.dart';

import '../view_models/chat_view_model.dart';
import '../view_models/contact_list_view_model.dart';
import '../view_models/conversation_chat_view_model.dart';
import '../view_models/login_view_model.dart';

class ProviderService {
  ProviderService._();

  static ChangeNotifierProvider<KeyboardViewModel> keyboardProvider =
      StateService.createProvider(() => KeyboardViewModel());
  static ChangeNotifierProvider<HomeScreenViewmodel> homeScreenProvider =
      StateService.createProvider(() => HomeScreenViewmodel());
  static ChangeNotifierProvider<KeyboardThemeViewmodel> keyboardThemeProvider =
      StateService.createProvider(() => KeyboardThemeViewmodel());
  static ChangeNotifierProvider<ContactHistoryService>
      contactHistoryServiceProvider =
      StateService.createProvider(() => ContactHistoryService());
  static Provider contactDatabaseProvider = Provider<ContactDatabase>((ref) {
    return ContactDatabase();
  });

  static ChangeNotifierProvider<LoginViewmodel> loginProvider =
      StateService.createProvider(() => LoginViewmodel());
  static ChangeNotifierProvider<ContactsViewmodel> contactsProvider =
      StateService.createProvider(() => ContactsViewmodel());
  static ChangeNotifierProvider<ConversationChatViewModel>
      conversationChatProvider =
      StateService.createProvider(() => ConversationChatViewModel());
  static ChangeNotifierProvider<ChatViewModel> chatProvider =
      StateService.createProvider(() => ChatViewModel());
  static ChangeNotifierProvider<ConnectionViewmodel> connectionProvider =
      StateService.createProvider(() => ConnectionViewmodel());
}
