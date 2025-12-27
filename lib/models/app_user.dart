enum UserRole { surgeon, doctor, staff }

class AppUser {
  final String username;
  final UserRole role;
  const AppUser(this.username, this.role);
}
