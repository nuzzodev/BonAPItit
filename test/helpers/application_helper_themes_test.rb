# test/helpers/application_helper_themes_test.rb
require "test_helper"

class ApplicationHelperThemesTest < ActionView::TestCase
  include ApplicationHelper

  NEW_THEMES = %w[navidad halloween marisqueria rave].freeze
  LEGACY_THEMES = %w[oliva burger candy healthy beer protein].freeze

  test "nuevos temas se mantienen junto a los existentes" do
    assert_equal (LEGACY_THEMES + NEW_THEMES), ApplicationHelper::THEMES
  end

  test "cada tema tiene descripción, icono y 5 swatches" do
    ApplicationHelper::THEMES.each do |theme|
      assert theme_description(theme).present?, "falta descripción para #{theme}"
      assert theme_icon(theme).present?, "falta icono para #{theme}"
      assert_equal 5, theme_swatches(theme).size, "swatches para #{theme}"
      theme_swatches(theme).each { |hex| assert_match(/\A#[0-9A-Fa-f]{6}\z/, hex) }
    end
  end

  test "Marisquería se muestra con acento y el resto con humanize" do
    assert_equal "Marisquería", theme_label("marisqueria")
    assert_equal "Navidad", theme_label("navidad")
    assert_equal "Halloween", theme_label("halloween")
    assert_equal "Rave", theme_label("rave")
    assert_equal "Oliva", theme_label("oliva")
  end
end
