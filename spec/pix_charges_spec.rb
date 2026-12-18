# frozen_string_literal: true

require "pix_charges"

RSpec.describe PixCharges do
  it "Versão deve ser = 0.1.0" do
    expect(PixCharges::VERSION).to eq("0.1.0")
  end
end
