enum BookSort {
  title('По названию'),
  author('По автору'),
  year('По году'),
  rating('По рейтингу');

  final String label;
  const BookSort(this.label);
}
