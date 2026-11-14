import 'package:flutter/material.dart';

class FlavorNode {
  final String name;
  final String description;
  final Color color;
  final List<FlavorNode> children;
  FlavorNode(this.name, this.description, this.color, [this.children = const []]);
}