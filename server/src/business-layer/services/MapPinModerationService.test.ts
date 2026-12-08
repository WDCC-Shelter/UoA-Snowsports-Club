import { storage } from "business-layer/security/Firebase"
import type { MapPin, SafeSearchResult } from "data-layer/models/MapPin"
import MapPinService from "data-layer/services/MapPinService"
import { Timestamp } from "firebase-admin/firestore"
import { cleanFirestore } from "test-config/TestUtils"
import MapPinImageService from "./MapPinImageService"
import MapPinModerationService, {
  MAX_MODERATION_ATTEMPTS
} from "./MapPinModerationService"

const mapPinService = new MapPinService()
const imageService = new MapPinImageService()

const clean: SafeSearchResult = {
  adult: "VERY_UNLIKELY",
  racy: "UNLIKELY",
  violence: "VERY_UNLIKELY",
  medical: "VERY_UNLIKELY",
  spoof: "UNLIKELY"
}

/**
 * The SafeSearch result for each image, keyed by the image's contents
 */
const results: Record<string, SafeSearchResult | "error"> = {
  "clean-image": clean,
  "borderline-image": { ...clean, adult: "LIKELY" },
  "explicit-image": { ...clean, adult: "VERY_LIKELY" },
  "broken-image": "error"
}

const fakeCheck = jest.fn(async (image: Buffer) => {
  const result = results[image.toString()]
  if (result === "error") throw new Error("Vision unavailable")
  return result
})

const seedPin = async (
  id: string,
  imageContents: string,
  overrides: Partial<MapPin> = {}
) => {
  const imagePath = MapPinImageService.imagePathFor("uploader", id)
  await storage.bucket().file(imagePath).save(Buffer.from(imageContents))
  await mapPinService.createMapPin(id, {
    type: "sticker",
    latitude: -36.8485,
    longitude: 174.7633,
    geohash: MapPinService.geohashFor(-36.8485, 174.7633),
    image_path: imagePath,
    uploader_id: "uploader",
    created_at: Timestamp.now(),
    moderation_status: "pending",
    ...overrides
  })
  return imagePath
}

describe("MapPinModerationService", () => {
  afterEach(async () => {
    fakeCheck.mockClear()
    await cleanFirestore()
    await storage.bucket().deleteFiles({ prefix: "map-pins/" })
  })

  it("approves, flags and removes pending pins based on their photo", async () => {
    await seedPin("clean-pin", "clean-image")
    await seedPin("borderline-pin", "borderline-image")
    const explicitPath = await seedPin("explicit-pin", "explicit-image")

    const summary = await new MapPinModerationService(
      fakeCheck
    ).moderatePendingPins()

    expect(summary).toEqual({
      approved: 1,
      flagged: 1,
      removed: 1,
      failed: 0,
      gaveUp: 0
    })

    const approved = await mapPinService.getMapPinById("clean-pin")
    expect(approved?.moderation_status).toBe("approved")
    expect(approved?.moderated_at).toBeDefined()
    expect(approved?.safe_search).toEqual(clean)

    const flagged = await mapPinService.getMapPinById("borderline-pin")
    expect(flagged?.moderation_status).toBe("flagged")
    expect(flagged?.safe_search?.adult).toBe("LIKELY")

    expect(await mapPinService.getMapPinById("explicit-pin")).toBeUndefined()
    expect(await imageService.imageExists(explicitPath)).toBe(false)
  })

  it("only checks pending pins", async () => {
    await seedPin("already-approved", "clean-image", {
      moderation_status: "approved"
    })
    await seedPin("already-flagged", "borderline-image", {
      moderation_status: "flagged"
    })

    const summary = await new MapPinModerationService(
      fakeCheck
    ).moderatePendingPins()

    expect(fakeCheck).not.toHaveBeenCalled()
    expect(summary).toEqual({
      approved: 0,
      flagged: 0,
      removed: 0,
      failed: 0,
      gaveUp: 0
    })
  })

  it("leaves pins pending when checking fails, so they are retried", async () => {
    await seedPin("broken-pin", "broken-image")
    await seedPin("clean-pin", "clean-image")
    const consoleError = jest.spyOn(console, "error").mockImplementation()

    const summary = await new MapPinModerationService(
      fakeCheck
    ).moderatePendingPins()

    expect(summary).toEqual({
      approved: 1,
      flagged: 0,
      removed: 0,
      failed: 1,
      gaveUp: 0
    })
    const broken = await mapPinService.getMapPinById("broken-pin")
    expect(broken?.moderation_status).toBe("pending")
    expect(broken?.moderation_attempts).toBe(1)
    expect(broken?.moderation_error).toBe("Vision unavailable")
    consoleError.mockRestore()
  })

  it("gives up after the last attempt and sends the pin to admins", async () => {
    await seedPin("broken-pin", "broken-image")
    const consoleError = jest.spyOn(console, "error").mockImplementation()
    const consoleWarn = jest.spyOn(console, "warn").mockImplementation()
    const service = new MapPinModerationService(fakeCheck)

    for (let run = 1; run < MAX_MODERATION_ATTEMPTS; run++) {
      expect((await service.moderatePendingPins()).failed).toBe(1)
    }
    expect(await service.moderatePendingPins()).toEqual({
      approved: 0,
      flagged: 0,
      removed: 0,
      failed: 0,
      gaveUp: 1
    })

    const pin = await mapPinService.getMapPinById("broken-pin")
    expect(pin?.moderation_status).toBe("flagged")
    expect(pin?.moderation_error).toBe("Vision unavailable")

    // No longer pending, so it's never checked again
    await service.moderatePendingPins()
    expect(fakeCheck).toHaveBeenCalledTimes(MAX_MODERATION_ATTEMPTS)
    consoleError.mockRestore()
    consoleWarn.mockRestore()
  })

  it("never checks a pin that has used up its attempts", async () => {
    // i.e the last attempt's failure couldn't be recorded
    await seedPin("stuck-pin", "clean-image", {
      moderation_attempts: MAX_MODERATION_ATTEMPTS
    })
    const consoleWarn = jest.spyOn(console, "warn").mockImplementation()

    const summary = await new MapPinModerationService(
      fakeCheck
    ).moderatePendingPins()

    expect(fakeCheck).not.toHaveBeenCalled()
    expect(summary.gaveUp).toBe(1)
    expect(
      (await mapPinService.getMapPinById("stuck-pin"))?.moderation_status
    ).toBe("flagged")
    consoleWarn.mockRestore()
  })

  it("clears an earlier failure once a check succeeds", async () => {
    await seedPin("flaky-pin", "clean-image", {
      moderation_attempts: 1,
      moderation_error: "Vision unavailable"
    })

    await new MapPinModerationService(fakeCheck).moderatePendingPins()

    const pin = await mapPinService.getMapPinById("flaky-pin")
    expect(pin?.moderation_status).toBe("approved")
    expect(pin?.moderation_attempts).toBe(2)
    expect(pin?.moderation_error).toBeUndefined()
  })

  it("checks at most the given number of pins per run", async () => {
    await Promise.all(
      [1, 2, 3].map((n) => seedPin(`pin-${n}-1234`, "clean-image"))
    )

    const summary = await new MapPinModerationService(
      fakeCheck
    ).moderatePendingPins(2)

    expect(summary.approved).toBe(2)
    expect(await mapPinService.getPendingMapPins(10)).toHaveLength(1)
  })
})
