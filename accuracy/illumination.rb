# frozen_string_literal: true

module Accuracy
  # The phase angle and the illuminated fraction of the Moon and the planets,
  # seen from the centre of the Earth, compared with Opale's `phase` and `il`
  # quantities for apparent places.
  #
  # `tolerance` is the largest difference the comparison accepts, as a phase
  # angle in milliarcseconds and an illuminated fraction. `tolerances`
  # overrides it for single bodies.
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

  # Opale rounds the illuminated fraction to three decimals.
  FRACTION_TOLERANCE = 0.00051

  ILLUMINATION = IlluminationCheck.new(
    name: "illumination",
    description: "Phase angle and illuminated fraction",
    bodies: [MOON, *PLANETS],
    samplings: TT_SAMPLINGS,
    tolerance: {phase_angle_mas: 0.02, illuminated_fraction: FRACTION_TOLERANCE},
    tolerances: {
      "Moon" => {phase_angle_mas: 1.5, illuminated_fraction: FRACTION_TOLERANCE},
      "Mercury" => {phase_angle_mas: 0.6, illuminated_fraction: FRACTION_TOLERANCE},
      "Venus" => {phase_angle_mas: 0.15, illuminated_fraction: FRACTION_TOLERANCE},
      "Mars" => {phase_angle_mas: 0.07, illuminated_fraction: FRACTION_TOLERANCE}
    }
  )
end
