# frozen_string_literal: true

class TinValidationsController < ApplicationController
  def validate
    result = TinValidator.validate(
      country: params[:country],
      number: params[:number]
    )

    response = {
      valid: result[:valid],
      tin_type: result[:tin_type],
      formatted_tin: result[:formatted],
      errors: result[:errors] || []
    }
    response[:business_registration] = result[:business_registration] if result.key?(:business_registration) && result[:business_registration]

    render json: response
  end
end
