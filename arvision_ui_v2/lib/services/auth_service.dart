class AuthService {
  static bool isLoggedIn = false;
  
  // ✨ NEW: App ab hamesha yaad rakhegi ke current user kaun hai
  static int currentUserId = 0; 

  static void login(int userId) {
    isLoggedIn = true;
    currentUserId = userId; // ID save kar li
  }

  static void logout() {
    isLoggedIn = false;
    currentUserId = 0;
  }
}