# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "test_helper"
require_relative "dummy/config/environment"

require "rails/test_help"

class RecordingStudioDeclarationsTest < ActiveSupport::TestCase
  test "dummy recordable declarations validate and expose parent/root introspection" do
    assert RecordingStudio.validate_recordable_declarations!
    assert_equal %w[Workspace AdminRoot], RecordingStudio.root_recordable_types
    assert_equal %w[Workspace Folder], RecordingStudio.allowed_parent_types_for("Folder")
    assert_equal %w[Workspace Folder], RecordingStudio.allowed_parent_types_for(Page)
  end

  test "root recordable creates a root recording" do
    workspace = Workspace.create!(name: unique_name("Root Workspace"))
    actor = writer

    assert_nil RecordingStudio.root_recording_for(workspace)

    root_recording = RecordingStudio.create_root_recording!(workspace, actor: actor)
    again = RecordingStudio.create_root_recording!(workspace, actor: actor)

    assert_predicate root_recording, :persisted?
    assert_equal workspace, root_recording.recordable
    assert_nil root_recording.parent_recording_id
    assert_equal root_recording.id, root_recording.root_recording_id
    assert_equal root_recording, RecordingStudio.root_recording_for(workspace)
    assert_equal root_recording.id, again.id
    assert_equal 1, RecordingStudio::Event.where(recording_id: root_recording.id, action: "created").count
  end

  test "allowed child can be recorded under a workspace root" do
    root_recording = create_root!(Workspace.create!(name: unique_name("Child Workspace")))
    folder = Folder.new(name: unique_name("Allowed Folder"))

    event = as_workspace_owner(root_recording) do
      RecordingStudio.record!(
        action: "created",
        recordable: folder,
        root_recording: root_recording,
        parent_recording: root_recording
      )
    end

    assert_equal folder, event.recording.recordable
    assert_equal root_recording, event.recording.parent_recording
  end

  test "page can be recorded under allowed workspace and folder parents" do
    root_recording = create_root!(Workspace.create!(name: unique_name("Page Workspace")))
    folder_recording = nil
    workspace_page_recording = nil
    folder_page_recording = nil

    as_workspace_owner(root_recording) do
      folder_recording = record_child(Folder.new(name: unique_name("Page Folder")), root_recording, root_recording)
      workspace_page_recording = record_child(
        Page.new(title: unique_name("Workspace Page")),
        root_recording,
        root_recording
      )
      folder_page_recording = record_child(
        Page.new(title: unique_name("Folder Page")),
        root_recording,
        folder_recording
      )
    end

    assert_equal root_recording, workspace_page_recording.parent_recording
    assert_equal folder_recording, folder_page_recording.parent_recording
  end

  test "child recordable cannot be created as a root" do
    folder = Folder.create!(name: unique_name("Root Rejected Folder"))

    assert_raises(RecordingStudio::RootNotAllowed) do
      RecordingStudio.create_root_recording!(folder, actor: writer)
    end
  end

  test "parentless child under an existing root is invalid" do
    root_recording = create_root!(Workspace.create!(name: unique_name("Parentless Workspace")))
    folder = Folder.create!(name: unique_name("Parentless Folder"))
    recording = RecordingStudio::Recording.new(root_recording: root_recording, recordable: folder)

    assert_not recording.valid?
    assert_includes recording.errors[:parent_recording_id].join, "cannot be blank"
  end

  test "page cannot be recorded under another page" do
    root_recording = create_root!(Workspace.create!(name: unique_name("Invalid Page Workspace")))
    error = nil

    as_workspace_owner(root_recording) do
      page_recording = record_child(Page.new(title: unique_name("Parent Page")), root_recording, root_recording)
      error = assert_raises(RecordingStudio::InvalidParent) do
        record_child(Page.new(title: unique_name("Nested Page")), root_recording, page_recording)
      end
    end

    assert_equal "Page cannot be recorded under Page", error.message
  end

  test "accessible is enabled on workspace and the template example capability is absent" do
    assert RecordingStudio.capability_enabled?(:accessible, for: "Workspace")
    refute RecordingStudio.capability_enabled?(:accessible, for: "Folder")
    refute RecordingStudio.capability_enabled?(:accessible, for: "Page")

    refute RecordingStudio.registered_capabilities.key?(:example)
    refute RecordingStudio.capability_enabled?(:example, for: "Workspace")
    refute RecordingStudio.capability_enabled?(:example, for: "Folder")
    refute RecordingStudio.capability_enabled?(:example, for: "Page")
    assert_nil RecordingStudio.capability_options(:example, for: "Workspace")
  end

  private

  def record_child(recordable, root_recording, parent_recording)
    RecordingStudio.record!(
      action: "created",
      recordable: recordable,
      root_recording: root_recording,
      parent_recording: parent_recording
    ).recording
  end

  def as_workspace_owner(root_recording)
    user = User.create!(
      email: "writer-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )
    previous_actor = Current.actor
    Current.actor = user
    result = RecordingStudioAccessible.bootstrap_owner_access!(recording: root_recording, actor: user)
    raise result.error if result.respond_to?(:failure?) && result.failure?

    yield
  ensure
    Current.actor = previous_actor
  end

  def create_root!(recordable)
    RecordingStudio.create_root_recording!(recordable, actor: writer)
  end

  def writer
    User.create!(
      email: "root-writer-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )
  end

  def unique_name(prefix)
    "#{prefix} #{SecureRandom.hex(4)}"
  end
end
