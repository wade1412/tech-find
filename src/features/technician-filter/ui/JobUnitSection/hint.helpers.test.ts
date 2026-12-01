import { describe, it, expect } from "vitest";
import { makeUnit } from "../../../../entities/unit/testing/unit.factory";
import { makeFilterState } from "../../model/filterTestFixtures";
import { getHintMessage, HINT_MESSAGES } from "./hint.helpers";

const fridge = makeUnit({
  id: "fridge",
  name: "Fridge",
  slug: "fridge",
  can_be_installed: true,
});

const microwave = makeUnit({
  id: "microwave",
  name: "Microwave",
  slug: "microwave",
  can_be_installed: true,
});

const fridgeThatCantBeInstalled = makeUnit({
  id: "fridge",
  name: "Fridge",
  slug: "fridge",
  can_be_installed: false,
});

const gasStove = makeUnit({
  id: "stove-range",
  name: "Stove / Range",
  slug: "stove-range",
  can_be_gas: true,
  can_be_installed: true,
});

const dryer = makeUnit({
  id: "dryer",
  name: "Dryer",
  slug: "dryer",
  can_be_gas: true,
  can_be_installed: true,
  can_be_stacked: true,
});

const washer = makeUnit({
  id: "washer",
  name: "Washer",
  slug: "washer",
  can_be_installed: true,
  can_be_stacked: true,
});

describe("getHintMessage", () => {
  it("returns installation hint for heavy units", () => {
    const filter = makeFilterState({
      unitSlugs: [fridge.slug, dryer.slug],
      isInstallation: true,
    });

    const units = [fridge, gasStove, dryer];

    const hint = getHintMessage(filter, units);

    expect(hint).toEqual(HINT_MESSAGES.heavyUnitInstallation);
  });

  it("does not return installation hint if the selected unit is not considered heavy or cannot be installed in the unit properties", () => {
    const filter = makeFilterState({
      unitSlugs: [fridgeThatCantBeInstalled.slug, dryer.slug],
      isInstallation: true,
    });

    const units = [fridgeThatCantBeInstalled, dryer];

    const hint = getHintMessage(filter, units);

    expect(hint).toEqual(null);
  });

  it("returns stacked washer hint, when the stacked washer is selected", () => {
    const filter = makeFilterState({
      unitSlugs: [washer.slug, fridgeThatCantBeInstalled.slug],
      isStacked: true,
      isInstallation: false,
    });

    const units = [fridgeThatCantBeInstalled, gasStove, dryer, washer];

    const hint = getHintMessage(filter, units);

    expect(hint).toEqual(HINT_MESSAGES.stackedWasherService);
  });

  it("does not return a gas stove hint, if the stove has no gas property in its settings", () => {
    const stoveNoGas = { ...gasStove, can_be_gas: false };

    const filter = makeFilterState({
      unitSlugs: [dryer.slug, stoveNoGas.slug],
      isGas: true,
    });

    const units = [dryer, stoveNoGas];

    const hint = getHintMessage(filter, units);

    expect(hint).toBe(HINT_MESSAGES.stoveOrOven);
  });

  it("does not return a stacked washer hint, if the washer has no stacked property in its settings", () => {
    const washerNoStacked = { ...washer, can_be_stacked: false };

    const filter = makeFilterState({
      unitSlugs: [dryer.slug, washerNoStacked.slug],
      isStacked: true,
    });

    const units = [dryer, washerNoStacked];

    const hint = getHintMessage(filter, units);

    expect(hint).toBeNull();
  });

  it("return only one hint even when several criterias are met", () => {
    const filter = makeFilterState({
      unitSlugs: [washer.slug, fridge.slug, gasStove.slug, microwave.slug],
      isStacked: true,
      isInstallation: true,
    });

    const units = [fridge, gasStove, dryer, microwave, washer];

    const hint = getHintMessage(filter, units);

    expect(hint).toEqual(HINT_MESSAGES.heavyUnitInstallation);
  });

  it("returns installation hint over the stacked washer hint, when the stacked washer installation is selected", () => {
    const filter = makeFilterState({
      unitSlugs: [washer.slug, fridgeThatCantBeInstalled.slug],
      isStacked: true,
      isInstallation: true,
    });

    const units = [fridgeThatCantBeInstalled, gasStove, washer];

    const hint = getHintMessage(filter, units);

    expect(hint).toEqual(HINT_MESSAGES.heavyUnitInstallation);
  });
});
