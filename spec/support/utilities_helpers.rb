module UtilitiesHelpers
  def t(string, options={})
    I18n.t(string, **options)
  end

  # Runs the block after dragging the slider to its maximum but before releasing the mouse button
  def while_dragging_to_maximum(slider)
    mouse = page.driver.browser.action
    mouse.click_and_hold(slider.native).move_by(slider.native.size.width, 0).perform
    yield
  ensure
    page.driver.browser.action.release.perform
  end
end
