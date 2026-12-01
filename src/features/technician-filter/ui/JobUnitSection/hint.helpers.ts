import type { Unit } from "../../../../entities/unit/unit.types";
import type { FilterState } from "../../model/filter.types";

type HintMessageKey =
  | "stackedWasherService"
  | "heavyUnitInstallation"
  | "gasStove"
  | "microwave"
  | "stoveOrOven";

type HintMessageTemplate = Record<HintMessageKey, string>;
type HintMessage = (typeof HINT_MESSAGES)[HintMessageKey];

type CapabilityChecksResult = {
  isWasherSelectedAndCanBestacked: boolean;
  isWasherSelectedAndCanBeInstalled: boolean;
  isDryerSelectedAndCanBeInstalled: boolean;
  isStoveSelectedAndCanBeGas: boolean;
  isStoveSelectedAndCanBeGasAndInstalled: boolean;
  isBuiltInOvenSelectedAndCanBeInstalled: boolean;
  isFridgeSelectedAndCanBeInstalled: boolean;
};

export const HINT_MESSAGES: HintMessageTemplate = {
  heavyUnitInstallation:
    "A second technician (helper) is required for stacked washer/dryer units, double wall ovens, heavy refrigerators, and gas stoves.",
  stackedWasherService:
    "The technician can provide diagnostics by himself for stacked washer, but likely needs a second technician (helper) to provide any repairs.",
  gasStove:
    'Gas stoves are heavy and may require a technician equipped for built-in appliances. Also select "Built In Oven" to see technicians with the needed equipment.',
  microwave: `Confirm with the customer whether it is an over-the-range microwave or a microwave/oven combo. Combos require a technician equipped for built-in appliances — also select "Built In Oven" to see technicians with the needed equipment.`,
  stoveOrOven:
    "Confirm with the customer whether they have a range (oven with cooktop) or a built-in oven, and select the matching unit.",
};

const getCapabilityChecks = (
  selectedUnitSlugsSet: Set<string>,
  units: Unit[],
): CapabilityChecksResult => {
  const result: CapabilityChecksResult = {
    isWasherSelectedAndCanBestacked: false,
    isWasherSelectedAndCanBeInstalled: false,
    isDryerSelectedAndCanBeInstalled: false,
    isStoveSelectedAndCanBeGas: false,
    isStoveSelectedAndCanBeGasAndInstalled: false,
    isBuiltInOvenSelectedAndCanBeInstalled: false,
    isFridgeSelectedAndCanBeInstalled: false,
  };

  units.forEach((unit) => {
    switch (unit.slug) {
      case "washer":
        result.isWasherSelectedAndCanBestacked =
          selectedUnitSlugsSet.has("washer") && unit.can_be_stacked;
        result.isWasherSelectedAndCanBeInstalled =
          selectedUnitSlugsSet.has("washer") &&
          unit.can_be_installed &&
          unit.can_be_stacked;
        break;

      case "dryer":
        result.isDryerSelectedAndCanBeInstalled =
          selectedUnitSlugsSet.has("dryer") &&
          unit.can_be_installed &&
          unit.can_be_stacked;
        break;

      case "stove-range":
        result.isStoveSelectedAndCanBeGas =
          selectedUnitSlugsSet.has("stove-range") && unit.can_be_gas;

        result.isStoveSelectedAndCanBeGasAndInstalled =
          selectedUnitSlugsSet.has("stove-range") &&
          unit.can_be_installed &&
          unit.can_be_gas;
        break;

      case "built-in-oven":
        result.isBuiltInOvenSelectedAndCanBeInstalled =
          selectedUnitSlugsSet.has("built-in-oven") && unit.can_be_installed;
        break;

      case "fridge":
        result.isFridgeSelectedAndCanBeInstalled =
          selectedUnitSlugsSet.has("fridge") && unit.can_be_installed;
        break;
    }
  });

  return result;
};

export const getHintMessage = (
  filter: FilterState,
  units: Unit[] | undefined,
): HintMessage | null => {
  if (!units) return null;

  const selectedUnitSlugsSet = new Set(filter.unitSlugs);

  const capabilityChecks = getCapabilityChecks(selectedUnitSlugsSet, units);

  const isMicrowaveSelected = selectedUnitSlugsSet.has("microwave");
  const isStoveOrOvenSelected = selectedUnitSlugsSet.has("stove-range");

  // Check if the current selected units are heavy based on the capability checks
  const isHeavyUnitSelected =
    (filter.isStacked &&
      (capabilityChecks.isDryerSelectedAndCanBeInstalled ||
        capabilityChecks.isWasherSelectedAndCanBeInstalled)) ||
    (filter.isGas && capabilityChecks.isStoveSelectedAndCanBeGasAndInstalled) ||
    capabilityChecks.isBuiltInOvenSelectedAndCanBeInstalled ||
    capabilityChecks.isFridgeSelectedAndCanBeInstalled;

  // Assigned checks to constants for better readability
  const isHeavyUnitInstallation = filter.isInstallation && isHeavyUnitSelected;
  const isStackedWasherService =
    filter.isStacked && capabilityChecks.isWasherSelectedAndCanBestacked;
  const isGasStoveService =
    filter.isGas && capabilityChecks.isStoveSelectedAndCanBeGas;

  if (isHeavyUnitInstallation) {
    return HINT_MESSAGES.heavyUnitInstallation;
  }

  if (isStackedWasherService) {
    return HINT_MESSAGES.stackedWasherService;
  }

  if (isGasStoveService) {
    return HINT_MESSAGES.gasStove;
  }

  if (isMicrowaveSelected) {
    return HINT_MESSAGES.microwave;
  }

  if (isStoveOrOvenSelected) {
    return HINT_MESSAGES.stoveOrOven;
  }

  return null;
};
