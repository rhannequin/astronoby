# frozen_string_literal: true

require "set" # rubocop:disable Lint/RedundantRequireStatement

RSpec.describe Astronoby::Observer do
  describe "equivalence (#==)" do
    it "returns true when the observers are equivalent" do
      observer1 = described_class.new(
        latitude: Astronoby::Angle.from_degrees(45),
        longitude: Astronoby::Angle.from_degrees(90),
        elevation: Astronoby::Distance.from_meters(100),
        utc_offset: "+01:00",
        temperature: Astronoby::Temperature.from_kelvins(280),
        pressure: Astronoby::Pressure.from_millibars(10)
      )
      observer2 = described_class.new(
        latitude: Astronoby::Angle.from_degrees(45),
        longitude: Astronoby::Angle.from_degrees(90),
        elevation: Astronoby::Distance.from_meters(100),
        utc_offset: "+01:00",
        temperature: Astronoby::Temperature.from_kelvins(280),
        pressure: Astronoby::Pressure.from_millibars(10)
      )

      expect(observer1).to eq observer2
    end

    it "returns true when the observers are not equivalent" do
      observer1 = described_class.new(
        latitude: Astronoby::Angle.from_degrees(45),
        longitude: Astronoby::Angle.from_degrees(90),
        elevation: Astronoby::Distance.from_meters(100),
        utc_offset: "+01:00",
        temperature: Astronoby::Temperature.from_kelvins(280),
        pressure: Astronoby::Pressure.from_millibars(10)
      )
      observer2 = described_class.new(
        latitude: Astronoby::Angle.from_degrees(45),
        longitude: Astronoby::Angle.from_degrees(90),
        elevation: Astronoby::Distance.from_meters(100),
        utc_offset: "+01:00",
        temperature: Astronoby::Temperature.from_kelvins(280),
        pressure: Astronoby::Pressure.from_millibars(15)
      )

      expect(observer1).not_to eq observer2
    end
  end

  describe "hash equality" do
    it "makes an observer foundable as a Hash key" do
      observer1 = described_class.new(
        latitude: Astronoby::Angle.from_degrees(45),
        longitude: Astronoby::Angle.from_degrees(90),
        elevation: Astronoby::Distance.from_meters(100),
        utc_offset: "+01:00",
        temperature: Astronoby::Temperature.from_kelvins(280),
        pressure: Astronoby::Pressure.from_millibars(10)
      )
      observer2 = described_class.new(
        latitude: Astronoby::Angle.from_degrees(45),
        longitude: Astronoby::Angle.from_degrees(90),
        elevation: Astronoby::Distance.from_meters(100),
        utc_offset: "+01:00",
        temperature: Astronoby::Temperature.from_kelvins(280),
        pressure: Astronoby::Pressure.from_millibars(10)
      )
      map = {observer1 => :observer}

      expect(map[observer2]).to eq :observer
    end

    it "makes an observer foundable in a Set" do
      observer1 = described_class.new(
        latitude: Astronoby::Angle.from_degrees(45),
        longitude: Astronoby::Angle.from_degrees(90),
        elevation: Astronoby::Distance.from_meters(100),
        utc_offset: "+01:00",
        temperature: Astronoby::Temperature.from_kelvins(280),
        pressure: Astronoby::Pressure.from_millibars(10)
      )
      observer2 = described_class.new(
        latitude: Astronoby::Angle.from_degrees(45),
        longitude: Astronoby::Angle.from_degrees(90),
        elevation: Astronoby::Distance.from_meters(100),
        utc_offset: "+01:00",
        temperature: Astronoby::Temperature.from_kelvins(280),
        pressure: Astronoby::Pressure.from_millibars(10)
      )
      set = Set.new([observer1])

      expect(set.include?(observer2)).to be true
    end
  end

  describe "#temperature" do
    it "is 10 °C by default" do
      observer = described_class.new(
        latitude: Astronoby::Angle.zero,
        longitude: Astronoby::Angle.zero
      )

      expect(observer.temperature).to eq Astronoby::Temperature.from_celsius(10)
    end

    it "raises an error when given a number" do
      expect {
        described_class.new(
          latitude: Astronoby::Angle.zero,
          longitude: Astronoby::Angle.zero,
          temperature: 283.15
        )
      }.to raise_error(
        Astronoby::IncompatibleArgumentsError,
        "Expected temperature to be an Astronoby::Temperature, got 283.15"
      )
    end
  end

  describe "#latitude" do
    it "raises an error when given a number" do
      expect {
        described_class.new(latitude: 48.8, longitude: Astronoby::Angle.zero)
      }.to raise_error(
        Astronoby::IncompatibleArgumentsError,
        "Expected latitude to be an Astronoby::Angle, got 48.8"
      )
    end

    it "accepts the poles" do
      observer = described_class.new(
        latitude: Astronoby::Angle.from_degrees(-90),
        longitude: Astronoby::Angle.zero
      )

      expect(observer.latitude.degrees).to eq(-90)
    end

    it "raises an error beyond the poles" do
      expect {
        described_class.new(
          latitude: Astronoby::Angle.from_degrees(100),
          longitude: Astronoby::Angle.zero
        )
      }.to raise_error(
        Astronoby::IncompatibleArgumentsError,
        "Expected latitude to be between -90° and 90°, got +100° 0′ 0.0″"
      )
    end
  end

  describe "#longitude" do
    it "raises an error when given a number" do
      expect {
        described_class.new(latitude: Astronoby::Angle.zero, longitude: 2.3)
      }.to raise_error(
        Astronoby::IncompatibleArgumentsError,
        "Expected longitude to be an Astronoby::Angle, got 2.3"
      )
    end
  end

  describe "#elevation" do
    it "raises an error when given a number" do
      expect {
        described_class.new(
          latitude: Astronoby::Angle.zero,
          longitude: Astronoby::Angle.zero,
          elevation: 100
        )
      }.to raise_error(
        Astronoby::IncompatibleArgumentsError,
        "Expected elevation to be an Astronoby::Distance, got 100"
      )
    end
  end

  describe "#pressure" do
    it "returns the pressure at the observer's elevation" do
      observer = described_class.new(
        latitude: Astronoby::Angle.zero,
        longitude: Astronoby::Angle.zero,
        elevation: Astronoby::Distance.from_meters(100),
        temperature: Astronoby::Temperature.from_celsius(10)
      )

      expect(observer.pressure.millibars.ceil(4)).to eq 1001.0982
    end

    it "is the standard atmosphere at sea level by default" do
      observer = described_class.new(
        latitude: Astronoby::Angle.zero,
        longitude: Astronoby::Angle.zero
      )

      expect(observer.pressure).to eq Astronoby::Pressure.standard_atmosphere
    end

    it "returns the given pressure" do
      pressure = Astronoby::Pressure.from_millibars(990)
      observer = described_class.new(
        latitude: Astronoby::Angle.zero,
        longitude: Astronoby::Angle.zero,
        pressure: pressure
      )

      expect(observer.pressure).to eq pressure
    end

    it "raises an error when given a number" do
      expect {
        described_class.new(
          latitude: Astronoby::Angle.zero,
          longitude: Astronoby::Angle.zero,
          pressure: 1013.25
        )
      }.to raise_error(
        Astronoby::IncompatibleArgumentsError,
        "Expected pressure to be an Astronoby::Pressure, got 1013.25"
      )
    end
  end

  describe "#earth_fixed_rotation_matrix_for" do
    it "returns a Matrix" do
      time = Time.now
      instant = Astronoby::Instant.from_time(time)
      observer = described_class.new(
        latitude: Astronoby::Angle.zero,
        longitude: Astronoby::Angle.zero
      )

      matrix = observer.earth_fixed_rotation_matrix_for(instant)

      expect(matrix).to be_a(Matrix)
    end

    it "places the observer in the GCRS as ERFA does, Paris on 2025-06-01" do
      instant = Astronoby::Instant.from_time(Time.utc(2025, 6, 1))
      observer = described_class.new(
        latitude: Astronoby::Angle.from_degrees(48.8566),
        longitude: Astronoby::Angle.from_degrees(2.3522),
        elevation: Astronoby::Distance.from_meters(35)
      )
      true_of_date = Astronoby::Nutation.matrix_for(instant) *
        Astronoby::Precession.matrix_for(instant)

      position = true_of_date.transpose *
        observer.earth_fixed_rotation_matrix_for(instant) *
        observer.geocentric_position.map(&:m)

      # ERFA (pvtob, c2i06a): -1304230.597, -3993033.592, 4783487.278
      aggregate_failures do
        expect(position[0]).to be_within(0.2).of(-1_304_230.597)
        expect(position[1]).to be_within(0.2).of(-3_993_033.592)
        expect(position[2]).to be_within(0.2).of(4_783_487.278)
      end
    end

    it "places the observer in the GCRS as ERFA does, Paranal on 2010-03-15" do
      instant = Astronoby::Instant.from_time(Time.utc(2010, 3, 15, 18, 30))
      observer = described_class.new(
        latitude: Astronoby::Angle.from_degrees(-24.6272),
        longitude: Astronoby::Angle.from_degrees(-70.4042),
        elevation: Astronoby::Distance.from_meters(2635)
      )
      true_of_date = Astronoby::Nutation.matrix_for(instant) *
        Astronoby::Precession.matrix_for(instant)

      position = true_of_date.transpose *
        observer.earth_fixed_rotation_matrix_for(instant) *
        observer.geocentric_position.map(&:m)

      # ERFA (pvtob, c2i06a): 5443544.706, 2005393.294, -2648286.671
      aggregate_failures do
        expect(position[0]).to be_within(0.2).of(5_443_544.706)
        expect(position[1]).to be_within(0.2).of(2_005_393.294)
        expect(position[2]).to be_within(0.2).of(-2_648_286.671)
      end
    end
  end
end
