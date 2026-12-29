base class ExternalBase {
  const ExternalBase();
}

base mixin ExternalMixin<T> {
  T echo(T value) => value;
}

base mixin PrefixedMixin {
  String get prefixed => 'prefixed';
}
