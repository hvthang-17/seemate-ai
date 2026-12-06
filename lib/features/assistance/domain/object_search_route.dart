import '../../../shared/assistance_contracts/voice_command_contract.dart';
import '../../object_detection/domain/v1_detection_catalog.dart';

enum ObjectSearchRoute { askForTarget, local, online }

ObjectSearchRoute routeObjectSearch(CommandResult command) {
  final key = command.targetKey;
  if (key != null && v1DetectionLabels.containsValue(key)) {
    return ObjectSearchRoute.local;
  }
  return key != null || command.targetName != null
      ? ObjectSearchRoute.online
      : ObjectSearchRoute.askForTarget;
}
