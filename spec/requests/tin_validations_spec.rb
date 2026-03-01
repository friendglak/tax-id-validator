# frozen_string_literal: true

require "rails_helper"

RSpec.describe "TinValidations", type: :request do
  describe "GET /tin/validate" do
    context "with valid CA GST" do
      it "formats 9 digits with RT0001 suffix" do
        get "/tin/validate", params: { country: "CA", number: "123456789" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["tin_type"]).to eq("ca_gst")
        expect(json["formatted_tin"]).to eq("123456789RT0001")
        expect(json["errors"]).to eq([])
      end

      it "accepts already formatted CA GST" do
        get "/tin/validate", params: { country: "CA", number: "123456789RT0001" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["formatted_tin"]).to eq("123456789RT0001")
      end
    end

    context "with valid AU ABN" do
      it "formats 11 digits without spaces" do
        get "/tin/validate", params: { country: "AU", number: "10120000004" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["tin_type"]).to eq("au_abn")
        expect(json["formatted_tin"]).to eq("10 120 000 004")
        expect(json["errors"]).to eq([])
      end

      it "accepts AU ABN with spaces" do
        get "/tin/validate", params: { country: "AU", number: "10 120 000 004" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["formatted_tin"]).to eq("10 120 000 004")
      end

      it "validates 10000000000 as valid (checksum)" do
        get "/tin/validate", params: { country: "AU", number: "10000000000" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["tin_type"]).to eq("au_abn")
      end

      it "rejects 10120000005 as invalid (checksum fails)" do
        get "/tin/validate", params: { country: "AU", number: "10120000005" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).to include("invalid checksum")
      end
    end

    context "with valid AU ACN" do
      it "formats 9 digits as NNN NNN NNN" do
        get "/tin/validate", params: { country: "AU", number: "101200000" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["tin_type"]).to eq("au_acn")
        expect(json["formatted_tin"]).to eq("101 200 000")
      end
    end

    context "with valid IN GST" do
      it "validates and returns formatted 15-char format" do
        get "/tin/validate", params: { country: "IN", number: "22BCDEF1G2FH1Z5" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["tin_type"]).to eq("in_gst")
        expect(json["formatted_tin"]).to eq("22BCDEF1G2FH1Z5")
        expect(json["errors"]).to eq([])
      end
    end

    context "with invalid input" do
      it "returns error for invalid country" do
        get "/tin/validate", params: { country: "XX", number: "123456789" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).to include(match(/unsupported country/))
      end

      it "returns error for empty number" do
        get "/tin/validate", params: { country: "CA", number: "" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).to include("number is required")
      end

      it "returns error for wrong AU format" do
        get "/tin/validate", params: { country: "AU", number: "12345" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).not_to be_empty
      end

      it "returns error for wrong CA format" do
        get "/tin/validate", params: { country: "CA", number: "123" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).not_to be_empty
      end

      it "returns error for wrong IN GST format" do
        get "/tin/validate", params: { country: "IN", number: "22BCDEF" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).not_to be_empty
      end
    end
  end
end
