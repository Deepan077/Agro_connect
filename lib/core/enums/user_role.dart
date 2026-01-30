enum UserRole {
  farmer('Farmer'),
  worker('Worker'),
  equipmentHolder('Equipment Holder'),
  shopOwner('Shop Owner'),
  buyer('Buyer');

  final String label;
  const UserRole(this.label);
}
