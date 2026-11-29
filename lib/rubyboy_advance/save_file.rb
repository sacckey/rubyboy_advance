# frozen_string_literal: true

module RubyboyAdvance
  # The cartridge's save memory, byte for byte, as a file beside the ROM
  class SaveFile
    attr_reader :path

    def initialize(rom_path, data)
      @rom_path = rom_path
      @path = "#{rom_path.delete_suffix(File.extname(rom_path))}.sav"
      @data = data
      @saved = data.dup
    end

    # true when saving would replace the ROM, as with a ROM named game.sav
    def rom?
      File.identical?(@rom_path, @path)
    end

    # false for a file larger than the save memory, which is of another kind of cartridge
    def load
      return true unless File.exist?(@path)

      bytes = File.binread(@path).bytes
      return false if bytes.size > @data.size

      bytes.each_with_index { |byte, i| @data[i] = byte }
      @saved = @data.dup
      true
    end

    # Only what has changed, so that a ROM that saves nothing leaves no file
    # ponytail: called on exit only; a killed process loses what was saved since it started
    def save
      return if @data == @saved

      File.binwrite("#{@path}.tmp", @data.pack('C*'))
      File.rename("#{@path}.tmp", @path)
    end
  end
end
