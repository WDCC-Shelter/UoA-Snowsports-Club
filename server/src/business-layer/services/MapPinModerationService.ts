import { storage } from "business-layer/security/Firebase"
import { decideModeration } from "business-layer/utils/MapPinModeration"
import type { SafeSearchResult } from "data-layer/models/MapPin"
import MapPinService from "data-layer/services/MapPinService"
import MapPinImageService from "./MapPinImageService"
import SafeSearchService from "./SafeSearchService"

/**
 * The maximum number of pins checked in one run, to keep runs short and well
 * within the free 1000 images a month
 */
export const MAX_PINS_PER_RUN = 50

/**
 * How many times a pin's photo is checked before giving up and sending it to
 * admins to review. Caps the (billable) checks per pin if something keeps failing.
 */
export const MAX_MODERATION_ATTEMPTS = 3

/**
 * Error messages are stored on the pin, so keep them short
 */
const MAX_ERROR_LENGTH = 300

export type ModerationRunSummary = {
  approved: number
  flagged: number
  removed: number
  /**
   * Failed, and will be retried on a later run
   */
  failed: number
  /**
   * Failed for the last allowed time, so flagged for an admin to review
   */
  gaveUp: number
}

type CheckImage = (image: Buffer) => Promise<SafeSearchResult>

/**
 * Checks the photos of pins that haven't been checked yet, and approves, hides
 * (flags) or deletes them
 */
export default class MapPinModerationService {
  /**
   * @param checkImage how photos are checked, defaults to Cloud Vision SafeSearch
   */
  constructor(
    private readonly checkImage: CheckImage = (image) =>
      new SafeSearchService().check(image),
    private readonly mapPinService = new MapPinService(),
    private readonly imageService = new MapPinImageService()
  ) {}

  public async moderatePendingPins(
    limit: number = MAX_PINS_PER_RUN
  ): Promise<ModerationRunSummary> {
    const summary: ModerationRunSummary = {
      approved: 0,
      flagged: 0,
      removed: 0,
      failed: 0,
      gaveUp: 0
    }
    const pins = await this.mapPinService.getPendingMapPins(limit)

    // One at a time, as volume is low and it keeps memory use small
    for (const pin of pins) {
      const attempts = (pin.moderation_attempts ?? 0) + 1

      // Normally flagged when the last attempt fails, this catches pins where
      // recording that failure didn't work
      if (attempts > MAX_MODERATION_ATTEMPTS) {
        await this.giveUp(pin.id, "Gave up after too many attempts", summary)
        continue
      }

      try {
        // Counted before checking, so a pin can't be checked again and again
        // if something after the check keeps failing
        await this.mapPinService.setModerationAttempts(pin.id, attempts)
      } catch (e) {
        console.error(
          `[map-pin-moderation] failed to start checking pin ${pin.id}`,
          e
        )
        summary.failed++
        continue
      }

      try {
        const [image] = await storage.bucket().file(pin.image_path).download()
        const result = await this.checkImage(image)

        switch (decideModeration(result)) {
          case "remove":
            await this.imageService.deleteImage(pin.image_path)
            await this.mapPinService.deleteMapPin(pin.id)
            // Logged so there's a record of what was removed and why
            console.warn(
              `[map-pin-moderation] removed pin ${pin.id} by ${pin.uploader_id}`,
              result
            )
            summary.removed++
            break
          case "flag":
            await this.mapPinService.setModerationStatus(
              pin.id,
              "flagged",
              result
            )
            summary.flagged++
            break
          case "approve":
            await this.mapPinService.setModerationStatus(
              pin.id,
              "approved",
              result
            )
            summary.approved++
            break
        }
      } catch (e) {
        const message = (e instanceof Error ? e.message : String(e)).slice(
          0,
          MAX_ERROR_LENGTH
        )
        console.error(
          `[map-pin-moderation] failed to check pin ${pin.id} (attempt ${attempts} of ${MAX_MODERATION_ATTEMPTS})`,
          e
        )

        if (attempts >= MAX_MODERATION_ATTEMPTS) {
          await this.giveUp(pin.id, message, summary)
        } else {
          // Left as pending so it's retried on a later run
          await this.mapPinService
            .recordModerationFailure(pin.id, message, false)
            .catch(() => {})
          summary.failed++
        }
      }
    }
    return summary
  }

  /**
   * Stops checking a pin and hides it until an admin reviews it
   */
  private async giveUp(
    id: string,
    error: string,
    summary: ModerationRunSummary
  ) {
    try {
      await this.mapPinService.recordModerationFailure(id, error, true)
      console.warn(
        `[map-pin-moderation] gave up checking pin ${id}, flagged for admin review`
      )
      summary.gaveUp++
    } catch (e) {
      console.error(`[map-pin-moderation] failed to flag pin ${id}`, e)
      summary.failed++
    }
  }
}
