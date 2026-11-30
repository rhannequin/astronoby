# frozen_string_literal: true

module Accuracy
  # The phase angle and the illuminated fraction of the Moon and the planets,
  # seen from the centre of the Earth, compared with Opale's `phase` and `il`
  # quantities for apparent places.
  #
  # `tolerance` is the largest difference the comparison accepts, as a phase
  # angle in arcseconds and an illuminated fraction. `tolerances` overrides it
  # for single bodies.
  IlluminationCheck = Data.define(
    :name,
    :description,
    :bodies,
    :samplings,
    :tolerance,
    :tolerances
  ) do
    def tolerance_for(body_name)
      tolerances.fetch(body_name, tolerance)
    end

    def samples_per_body
      samplings.sum(&:nbd)
    end
  end

  # Opale rounds the illuminated fraction to three decimals, 0.0005 at most,
  # and the phase angle difference adds up to 0.00006.
  FRACTION_TOLERANCE = 0.0006

  ILLUMINATION = IlluminationCheck.new(
    name: "illumination",
    description: "Phase angle and illuminated fraction",
    bodies: [MOON, *PLANETS],
    samplings: TT_SAMPLINGS,
    tolerance: {phase_angle_arcsec: 27, illuminated_fraction: FRACTION_TOLERANCE},
    tolerances: {
      "Moon" => {phase_angle_arcsec: 1, illuminated_fraction: FRACTION_TOLERANCE},
      "Venus" => {phase_angle_arcsec: 9, illuminated_fraction: FRACTION_TOLERANCE},
      "Mars" => {phase_angle_arcsec: 12, illuminated_fraction: FRACTION_TOLERANCE}
    }
  )
end
