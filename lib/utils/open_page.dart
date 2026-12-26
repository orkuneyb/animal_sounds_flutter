import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../front/round_card.dart';
import '../services/ad_breaks.dart';

/// Opens [page], unless an ad is about to cover the page a child is on. With
/// [thenBreak] a full-screen ad may come on the way back, see [AdBreaks].
Future<void> openPage(
  BuildContext context,
  Widget page, {
  bool thenBreak = false,
}) async {
  final breaks = context.read<AdBreaks>();
  if (breaks.adOpens) return;
  await Navigator.push(
      context, MaterialPageRoute<void>(builder: (_) => page));
  if (!thenBreak) return;
  if (breaks.adWaits && context.mounted) return endRound(context, const []);
  breaks.take();
}
