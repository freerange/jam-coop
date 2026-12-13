# frozen_string_literal: true

require 'test_helper'

module Admin
  class TracksControllerTestAsArtist < ActionDispatch::IntegrationTest
    setup do
      @album = create(:draft_album, :with_tracks)
      user = create(:user)
      user.artists << @album.artist
      log_in_as(user)
    end

    test 'should get new' do
      get new_admin_artist_album_track_path(@album.artist, @album)
      assert_response :success
    end

    test 'should create track' do
      assert_difference('Track.count') do
        post admin_artist_album_tracks_path(@album.artist, @album), params: {
          track: { title: 'New Track', original: fixture_file_upload('one.wav', 'audio/wav') }
        }
      end
      assert_redirected_to admin_artist_album_path(@album.artist, @album)
    end

    test 'should create multiple tracks' do
      blobs = [
        ActiveStorage::Blob.create_and_upload!(
          io: file_fixture('one.wav').open,
          filename: 'one.wav',
          content_type: 'audio/wav'
        ),
        ActiveStorage::Blob.create_and_upload!(
          io: file_fixture('two.wav').open,
          filename: 'two.wav',
          content_type: 'audio/wav'
        )
      ]

      assert_difference('Track.count', 2) do
        post create_multiple_admin_artist_album_tracks_path(@album.artist, @album), params: {
          original: blobs.map(&:signed_id)
        }
      end

      track1, track2 = Track.last(2)
      assert_equal(track1.title, 'one')
      assert_equal(track2.title, 'two')
      assert_redirected_to admin_artist_album_path(@album.artist, @album)
      assert_equal 'Tracks added', flash[:notice]
    end

    test 'should handle no files being selected' do
      post create_multiple_admin_artist_album_tracks_path(@album.artist, @album), params: { original: [] }

      assert_response :unprocessable_content
    end

    test 'should obtains track title from metadata or filename when creating multiple tracks' do
      blobs = [
        ActiveStorage::Blob.create_and_upload!(
          io: file_fixture('track-with-title.flac').open,
          filename: 'track-with-title.flac',
          content_type: 'audio/flac'
        ),
        ActiveStorage::Blob.create_and_upload!(
          io: file_fixture('track.flac').open,
          filename: 'track.flac',
          content_type: 'audio/flac'
        )
      ]

      post create_multiple_admin_artist_album_tracks_path(@album.artist, @album), params: {
        original: blobs.map(&:signed_id)
      }

      track1, track2 = Track.last(2)
      assert_equal(track1.title, 'track-title')
      assert_equal(track2.title, 'track')
    end

    test 'should get edit' do
      get edit_admin_artist_album_track_path(@album.artist, @album, @album.tracks.first)
      assert_response :success
    end

    test 'should update track' do
      patch admin_artist_album_track_path(@album.artist, @album, @album.tracks.first),
            params: { track: { title: 'New title' } }
      assert_redirected_to admin_artist_album_path(@album.artist, @album)
    end

    test 'should delete track' do
      assert_difference('Track.count', -1) do
        delete admin_artist_album_track_path(@album.artist, @album, @album.tracks.first)
      end
    end

    test '#move_higher should move the last track to the first position' do
      @track = @album.tracks.last

      assert_difference -> { @track.reload.position }, -1 do
        post move_higher_admin_artist_album_track_path(@track.artist, @track.album, @track)
      end

      assert_redirected_to admin_artist_album_path(@track.artist, @track.album)
    end

    test '#move_lower should move the first track to the last position' do
      @track = @album.tracks.first

      assert_difference -> { @track.reload.position }, 1 do
        post move_lower_admin_artist_album_track_path(@track.artist, @track.album, @track)
      end

      assert_redirected_to admin_artist_album_path(@track.artist, @track.album)
    end
  end

  class TracksControllerTestAsAdmin < ActionDispatch::IntegrationTest
    setup do
      @admin = create(:user, admin: true)
      @album = create(:draft_album)
      @track = create(:track, album: @album)

      log_in_as(@admin)
    end

    test 'should get new' do
      get new_admin_artist_album_track_path(@album.artist, @album)
      assert_response :success
    end

    test 'should create track' do
      assert_difference('Track.count') do
        post admin_artist_album_tracks_path(@album.artist, @album), params: {
          track: { title: 'New Track', original: fixture_file_upload('one.wav', 'audio/wav') }
        }
      end
      assert_redirected_to admin_artist_album_path(@album.artist, @album)
    end
  end
end
