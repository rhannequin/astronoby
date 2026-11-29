# frozen_string_literal: true

require "yaml"

RSpec.describe Astronoby do
  it "has a version number" do
    expect(Astronoby::VERSION).not_to be nil
  end

  it "cites the current version in CITATION.cff" do
    citation = YAML.safe_load_file(
      File.expand_path("../CITATION.cff", __dir__),
      permitted_classes: [Date]
    )

    expect(citation["version"]).to eq(Astronoby::VERSION)
  end
end
