package mobile;

#if mobile
import openfl.utils.Assets as OpenFlAssets;

using StringTools;

/**
 * On Android the game files live inside the APK, so `sys.FileSystem` and `sys.io.File`
 * cannot see them. This class answers the same questions using the asset manifest that
 * Lime embeds in the app. Lookups ignore letter case, like Windows does.
 */
class AssetFS
{
	static var files:Map<String, String>;
	static var folders:Map<String, String>;

	static function buildIndex():Void
	{
		if (files != null)
			return;

		files = new Map<String, String>();
		folders = new Map<String, String>();

		for (id in OpenFlAssets.list())
		{
			files.set(id.toLowerCase(), id);

			var slash:Int = id.lastIndexOf('/');
			while (slash > 0)
			{
				var folder:String = id.substr(0, slash);
				folders.set(folder.toLowerCase(), folder);
				slash = folder.lastIndexOf('/');
			}
		}
	}

	static function clean(path:String):String
	{
		if (path.startsWith('./'))
			path = path.substr(2);
		while (path.endsWith('/'))
			path = path.substr(0, path.length - 1);
		return path;
	}

	/** Returns the real asset id for a path, or the path itself when there is no match. **/
	public static function resolve(path:String):String
	{
		buildIndex();
		var wanted:String = clean(path);
		var found:String = files.get(wanted.toLowerCase());
		if (found == null)
			found = folders.get(wanted.toLowerCase());
		return (found != null) ? found : wanted;
	}

	public static function exists(path:String):Bool
	{
		buildIndex();
		var key:String = clean(path).toLowerCase();
		return files.exists(key) || folders.exists(key);
	}

	public static function readDirectory(path:String):Array<String>
	{
		buildIndex();
		var prefix:String = resolve(path) + '/';
		var seen:Map<String, Bool> = new Map<String, Bool>();
		var entries:Array<String> = [];

		for (id in files)
		{
			if (!id.startsWith(prefix))
				continue;

			var rest:String = id.substr(prefix.length);
			var slash:Int = rest.indexOf('/');
			var name:String = (slash < 0) ? rest : rest.substr(0, slash);
			if (name != '' && !seen.exists(name))
			{
				seen.set(name, true);
				entries.push(name);
			}
		}

		entries.sort(function(a:String, b:String):Int
		{
			return (a < b) ? -1 : ((a > b) ? 1 : 0);
		});
		return entries;
	}

	public static function getContent(path:String):String
	{
		var id:String = resolve(path);
		var text:String = OpenFlAssets.getText(id);
		if (text == null)
			throw 'Asset not found: $id';
		return text;
	}
}
#end
