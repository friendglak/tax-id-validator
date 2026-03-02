# frozen_string_literal: true

require "rails_helper"

def abn_xml_response(abn:, name:, gst:, state: "NSW", postcode: "2000")
  <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <abn_response>
      <request><identifiersearchrequest><abn>#{abn}</abn></identifiersearchrequest></request>
      <response>
        <businessEntity>
          <abn>#{abn}</abn>
          <organisationName>#{name}</organisationName>
          <goodsAndServicesTax>#{gst}</goodsAndServicesTax>
          <address><stateCode>#{state}</stateCode><postcode>#{postcode}</postcode></address>
        </businessEntity>
      </response>
    </abn_response>
  XML
end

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
        stub_request(:get, "http://localhost:8080/queryABN")
          .with(query: { abn: "10120000004" })
          .to_return(
            status: 200,
            body: abn_xml_response(abn: "10120000004", name: "Example Company Pty Ltd", gst: true, postcode: "2000"),
            headers: { "Content-Type" => "application/xml" }
          )

        get "/tin/validate", params: { country: "AU", number: "10120000004" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["tin_type"]).to eq("au_abn")
        expect(json["formatted_tin"]).to eq("10 120 000 004")
        expect(json["errors"]).to eq([])
      end

      it "accepts AU ABN with spaces" do
        stub_request(:get, "http://localhost:8080/queryABN")
          .with(query: { abn: "10120000004" })
          .to_return(
            status: 200,
            body: abn_xml_response(abn: "10120000004", name: "Example Company Pty Ltd", gst: true, postcode: "2000"),
            headers: { "Content-Type" => "application/xml" }
          )

        get "/tin/validate", params: { country: "AU", number: "10 120 000 004" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["formatted_tin"]).to eq("10 120 000 004")
      end

      it "validates 10000000000 as valid (checksum)" do
        stub_request(:get, "http://localhost:8080/queryABN")
          .with(query: { abn: "10000000000" })
          .to_return(
            status: 200,
            body: abn_xml_response(abn: "10000000000", name: "Test Company", gst: true, postcode: "2001"),
            headers: { "Content-Type" => "application/xml" }
          )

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

    context "PT3: ABN external validation (GST registration)" do
      it "returns invalid for 10000000000 when not registered for GST" do
        stub_request(:get, "http://localhost:8080/queryABN")
          .with(query: { abn: "10000000000" })
          .to_return(
            status: 200,
            body: abn_xml_response(abn: "10000000000", name: "Example Company Pty Ltd 2", gst: false, postcode: "2001"),
            headers: { "Content-Type" => "application/xml" }
          )

        get "/tin/validate", params: { country: "AU", number: "10000000000" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).to include("not registered for GST")
      end

      it "returns valid with business_registration for 10120000004" do
        stub_request(:get, "http://localhost:8080/queryABN")
          .with(query: { abn: "10120000004" })
          .to_return(
            status: 200,
            body: abn_xml_response(abn: "10120000004", name: "Example Company Pty Ltd", gst: true, postcode: "2000"),
            headers: { "Content-Type" => "application/xml" }
          )

        get "/tin/validate", params: { country: "AU", number: "10120000004" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(true)
        expect(json["business_registration"]).to eq(
          "name" => "Example Company Pty Ltd",
          "address" => "NSW 2000"
        )
      end

      it "returns error for 53004085616 when server returns 500" do
        stub_request(:get, "http://localhost:8080/queryABN")
          .with(query: { abn: "53004085616" })
          .to_return(status: 500)

        get "/tin/validate", params: { country: "AU", number: "53004085616" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).to include("registration API could not be reached")
      end

      it "returns error for 51824753556 when business is not registered (404)" do
        stub_request(:get, "http://localhost:8080/queryABN")
          .with(query: { abn: "51824753556" })
          .to_return(status: 404)

        get "/tin/validate", params: { country: "AU", number: "51824753556" }

        expect(response).to have_http_status(:ok)
        json = response.parsed_body
        expect(json["valid"]).to eq(false)
        expect(json["errors"]).to include("business is not registered")
      end
    end
  end
end
