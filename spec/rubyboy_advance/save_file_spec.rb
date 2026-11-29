# frozen_string_literal: true

require 'tmpdir'

RSpec.describe RubyboyAdvance::SaveFile do
  let(:dir) { Dir.mktmpdir }
  let(:rom_path) { File.join(dir, 'game.gba') }
  let(:path) { File.join(dir, 'game.sav') }
  let(:data) { Array.new(8, 0xFF) }
  let(:save_file) { described_class.new(rom_path, data) }

  after { FileUtils.remove_entry(dir) }

  describe 'path' do
    { 'game.gba' => 'game.sav', 'game' => 'game.sav', 'game.v2.gba' => 'game.v2.sav', 'v1.2/game' => 'v1.2/game.sav' }.each do |rom, sav|
      it "is #{sav} for #{rom}" do
        expect(described_class.new(rom, data).path).to eq(sav)
      end
    end
  end

  describe 'rom?' do
    it 'is true for a ROM named like its own save file' do
      File.binwrite(path, 'rom')

      expect(described_class.new(path, data).rom?).to be(true)
    end

    it 'is true when the save file is another name of the ROM' do
      File.binwrite(rom_path, 'rom')
      File.link(rom_path, path)

      expect(save_file.rom?).to be(true)
    end

    it 'is false without a save file' do
      File.binwrite(rom_path, 'rom')

      expect(save_file.rom?).to be(false)
    end

    it 'is false beside a save file of its own' do
      File.binwrite(rom_path, 'rom')
      File.binwrite(path, 'rom')

      expect(save_file.rom?).to be(false)
    end
  end

  describe 'save' do
    it 'writes the save memory once the game has changed it, and nothing else' do
      save_file
      data[1] = 0x12
      save_file.save

      expect([Dir.children(dir), File.binread(path).bytes]).to eq([['game.sav'], [0xFF, 0x12, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]])
    end

    it 'leaves no file when the game has changed nothing' do
      save_file.save

      expect(Dir.children(dir)).to eq([])
    end
  end

  describe 'load' do
    it 'does nothing without a file' do
      expect([save_file.load, data]).to eq([true, [0xFF] * 8])
    end

    it 'reads the file into the save memory' do
      File.binwrite(path, [1, 2, 3, 4, 5, 6, 7, 8].pack('C*'))

      expect([save_file.load, data]).to eq([true, [1, 2, 3, 4, 5, 6, 7, 8]])
    end

    it 'reads a shorter file into the start of the save memory' do
      File.binwrite(path, [1, 2, 3].pack('C*'))

      expect([save_file.load, data]).to eq([true, [1, 2, 3, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]])
    end

    it 'refuses a file larger than the save memory, and leaves both as they were' do
      File.binwrite(path, ([1] * 9).pack('C*'))

      expect([save_file.load, data, File.binread(path).bytes]).to eq([false, [0xFF] * 8, [1] * 9])
    end

    it 'is not written again while the game leaves it as it was' do
      File.binwrite(path, [1, 2, 3].pack('C*'))
      save_file.load
      File.delete(path)
      save_file.save

      expect(File.exist?(path)).to be(false)
    end

    it 'is written again once the game changes it' do
      File.binwrite(path, [1, 2, 3].pack('C*'))
      save_file.load
      data[7] = 9
      save_file.save

      expect(File.binread(path).bytes).to eq([1, 2, 3, 0xFF, 0xFF, 0xFF, 0xFF, 9])
    end
  end

  describe 'the save memory of a cartridge' do
    {
      RubyboyAdvance::Sram => 0x10000, RubyboyAdvance::Flash => 0x10000,
      RubyboyAdvance::Flash128 => 0x20000, RubyboyAdvance::Eeprom => 0x2000
    }.each do |cartram, size|
      it "is #{size} bytes of 0xFF for #{cartram} when new" do
        expect(cartram.new.data).to eq([0xFF] * size)
      end
    end

    it 'comes back with what the game wrote to it' do
      sram = RubyboyAdvance::Sram.new
      written = described_class.new(rom_path, sram.data)
      sram.write(0x1234, 0xAB)
      written.save
      restored = RubyboyAdvance::Sram.new
      described_class.new(rom_path, restored.data).load

      expect(restored.read(0x1234)).to eq(0xAB)
    end
  end
end
