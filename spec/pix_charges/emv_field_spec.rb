# frozen_string_literal: true

require "pix_charges/emv_field"

RSpec.describe PixCharges::EmvField do
  describe ".build" do
    it "monsta o campo com ID, tamanho e valor" do
      expect(described_class.build("00", "01")).to eq("000201")
    end

    it "completa o tamanho de um dígito com zero à esquerda" do
      expect(described_class.build("53", "986")).to eq("5303986")
    end

    it "conta os espaços no tamanho" do
      expect(described_class.build("59", "FULANO DE TAL")).to eq("5913FULANO DE TAL")
    end

    it "monta um campo com valor longo" do
      expect(described_class.build("01", "123e4567-e12b-12d1-a456-426655440000"))
        .to eq("0136123e4567-e12b-12d1-a456-426655440000")
    end
  end
end
