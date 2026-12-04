enum ElementCategory {
  alkaliMetal('Alkali metals'),
  alkalineEarthMetal('Alkaline-earth metals'),
  transitionMetal('Transition metals'),
  metalloid('Metalloids'),
  otherMetal('Other metals'),
  otherNonmetal('Other nonmetals'),
  halogen('Halogens'),
  nobleGas('Noble gases'),
  lanthanoid('Lanthanoid elements'),
  actinoid('Actinoid elements');

  const ElementCategory(this.label);
  final String label;
}
