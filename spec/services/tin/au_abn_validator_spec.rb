# frozen_string_literal: true

require "rails_helper"

RSpec.describe Tin::AuAbnValidator do
  describe ".validate" do
    it "returns valid for 10000000000" do
      result = described_class.validate("10000000000")
      expect(result[:valid]).to eq(true)
      expect(result[:errors]).to eq([])
    end

    it "returns valid for 10120000004" do
      result = described_class.validate("10120000004")
      expect(result[:valid]).to eq(true)
      expect(result[:formatted]).to eq("10 120 000 004")
    end

    it "returns invalid for 10120000005 (checksum fails)" do
      result = described_class.validate("10120000005")
      expect(result[:valid]).to eq(false)
      expect(result[:errors]).to include("invalid checksum")
    end

    it "returns invalid for wrong length" do
      result = described_class.validate("123456789")
      expect(result[:valid]).to eq(false)
      expect(result[:errors]).to include("must be 11 digits")
    end
  end
end
